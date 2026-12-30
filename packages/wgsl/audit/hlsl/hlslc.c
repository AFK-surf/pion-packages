// hlslc: compile one HLSL file with the real d3dcompiler_47.dll using the exact flags of
// pion-native gpu-v0.4.0 pion_gpu_d3d11.c (vs_4_0 / ps_4_0, PACK_MATRIX_COLUMN_MAJOR |
// ENABLE_STRICTNESS | OPTIMIZATION_LEVEL1), then dump reflection (cbuffers with sizes,
// bound resources and input signature) so semantics/registers can be checked.
// usage: hlslc.exe <file.hlsl> <entry> <vs_4_0|ps_4_0>
#include <windows.h>
#include <d3dcompiler.h>
#include <d3d11shader.h>
#include <stdio.h>
#include <stdlib.h>

typedef HRESULT(WINAPI *compile_fn)(LPCVOID, SIZE_T, LPCSTR, const D3D_SHADER_MACRO *, ID3DInclude *,
                                    LPCSTR, LPCSTR, UINT, UINT, ID3DBlob **, ID3DBlob **);
typedef HRESULT(WINAPI *disasm_fn)(LPCVOID, SIZE_T, UINT, LPCSTR, ID3DBlob **);
typedef HRESULT(WINAPI *reflect_fn)(LPCVOID, SIZE_T, REFIID, void **);

static const GUID IID_Refl = {0x8d536ca1, 0x0cca, 0x4956, {0xa8, 0x37, 0x78, 0x69, 0x63, 0x75, 0x55, 0x84}};

static int compile_one(const char *file, const char *entry, const char *profile, int wx);
int main(int argc, char **argv) {
  if (argc >= 3 && strcmp(argv[1], "-l") == 0) {
    FILE *lf = fopen(argv[2], "rb");
    char a[1024], b[256], c[64];
    int bad = 0;
    while (lf && fscanf(lf, "%1023s %255s %63s", a, b, c) == 3) {
      printf("=== %s %s %s\n", a, b, c);
      fflush(stdout);
      int rc = compile_one(a, b, c, 0);
      printf("=== rc %d\n", rc);
      fflush(stdout);
      fflush(stderr);
      if (rc) bad++;
    }
    printf("FAILED %d\n", bad);
    return bad ? 1 : 0;
  }
  if (argc < 4) {
    fprintf(stderr, "usage: hlslc file entry profile\n");
    return 2;
  }
  return compile_one(argv[1], argv[2], argv[3], argc >= 5 && strcmp(argv[4], "-WX") == 0);
}

static int compile_one(const char *file, const char *entry, const char *profile, int wx) {
  FILE *f = fopen(file, "rb");
  if (!f) {
    fprintf(stderr, "cannot open %s\n", file);
    return 2;
  }
  fseek(f, 0, SEEK_END);
  long n = ftell(f);
  fseek(f, 0, SEEK_SET);
  char *src = (char *)malloc((size_t)n + 1);
  fread(src, 1, (size_t)n, f);
  src[n] = 0;
  fclose(f);
  static HMODULE m = NULL;
  if (!m) m = LoadLibraryA("d3dcompiler_47.dll");
  if (!m) {
    fprintf(stderr, "no d3dcompiler_47.dll\n");
    return 2;
  }
  compile_fn comp;
  reflect_fn refl_f;
  FARPROC p1 = GetProcAddress(m, "D3DCompile");
  FARPROC p2 = GetProcAddress(m, "D3DReflect");
  memcpy(&comp, &p1, sizeof comp);
  memcpy(&refl_f, &p2, sizeof refl_f);
  UINT flags = D3DCOMPILE_PACK_MATRIX_COLUMN_MAJOR | D3DCOMPILE_ENABLE_STRICTNESS |
               D3DCOMPILE_OPTIMIZATION_LEVEL1;
  if (wx) {
    flags |= D3DCOMPILE_WARNINGS_ARE_ERRORS;
  }
  ID3DBlob *code = NULL, *err = NULL;
  HRESULT hr = comp(src, (SIZE_T)n, file, NULL, NULL, entry, profile, flags, 0, &code, &err);
  if (err) {
    fwrite(err->lpVtbl->GetBufferPointer(err), 1, err->lpVtbl->GetBufferSize(err), stderr);
  }
  if (FAILED(hr) || !code) {
    fprintf(stderr, "FAILED hr=0x%08lx\n", (unsigned long)hr);
    return 1;
  }
  ID3D11ShaderReflection *r = NULL;
  hr = refl_f(code->lpVtbl->GetBufferPointer(code), code->lpVtbl->GetBufferSize(code), &IID_Refl, (void **)&r);
  if (FAILED(hr) || !r) {
    fprintf(stderr, "reflect failed\n");
    return 1;
  }
  D3D11_SHADER_DESC sd;
  r->lpVtbl->GetDesc(r, &sd);
  for (UINT i = 0; i < sd.BoundResources; i++) {
    D3D11_SHADER_INPUT_BIND_DESC b;
    r->lpVtbl->GetResourceBindingDesc(r, i, &b);
    const char *t = b.Type == D3D_SIT_CBUFFER ? "b" : b.Type == D3D_SIT_TEXTURE ? "t" : b.Type == D3D_SIT_SAMPLER ? "s" : "?";
    if (b.Type == D3D_SIT_CBUFFER) {
      ID3D11ShaderReflectionConstantBuffer *cb = r->lpVtbl->GetConstantBufferByName(r, b.Name);
      D3D11_SHADER_BUFFER_DESC cd;
      cb->lpVtbl->GetDesc(cb, &cd);
      printf("bind %s%u %s size=%u\n", t, b.BindPoint, b.Name, cd.Size);
      for (UINT v = 0; v < cd.Variables; v++) {
        ID3D11ShaderReflectionVariable *var = cb->lpVtbl->GetVariableByIndex(cb, v);
        D3D11_SHADER_VARIABLE_DESC vd;
        var->lpVtbl->GetDesc(var, &vd);
        printf("  var %s off=%u size=%u\n", vd.Name, vd.StartOffset, vd.Size);
        ID3D11ShaderReflectionType *ty = var->lpVtbl->GetType(var);
        D3D11_SHADER_TYPE_DESC td;
        ty->lpVtbl->GetDesc(ty, &td);
        for (UINT k = 0; k < td.Members; k++) {
          ID3D11ShaderReflectionType *mt = ty->lpVtbl->GetMemberTypeByIndex(ty, k);
          D3D11_SHADER_TYPE_DESC md;
          mt->lpVtbl->GetDesc(mt, &md);
          printf("    member %s off=%u rows=%u cols=%u elems=%u\n", ty->lpVtbl->GetMemberTypeName(ty, k), md.Offset, md.Rows, md.Columns, md.Elements);
        }
      }
    } else {
      printf("bind %s%u %s\n", t, b.BindPoint, b.Name);
    }
  }
  for (UINT i = 0; i < sd.InputParameters; i++) {
    D3D11_SIGNATURE_PARAMETER_DESC pd;
    r->lpVtbl->GetInputParameterDesc(r, i, &pd);
    printf("in %s%u sv=%u\n", pd.SemanticName, pd.SemanticIndex, (unsigned)pd.SystemValueType);
  }
  for (UINT i = 0; i < sd.OutputParameters; i++) {
    D3D11_SIGNATURE_PARAMETER_DESC pd;
    r->lpVtbl->GetOutputParameterDesc(r, i, &pd);
    printf("out %s%u sv=%u\n", pd.SemanticName, pd.SemanticIndex, (unsigned)pd.SystemValueType);
  }
  if (getenv("HLSLC_DISASM")) {
    disasm_fn dis;
    FARPROC p3 = GetProcAddress(m, "D3DDisassemble");
    memcpy(&dis, &p3, sizeof dis);
    ID3DBlob *txt = NULL;
    if (SUCCEEDED(dis(code->lpVtbl->GetBufferPointer(code), code->lpVtbl->GetBufferSize(code), 0, NULL, &txt)) && txt) {
      fwrite(txt->lpVtbl->GetBufferPointer(txt), 1, txt->lpVtbl->GetBufferSize(txt) - 1, stdout);
    }
  }
  printf("OK\n");
  free(src);
  return 0;
}
