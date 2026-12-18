#define COBJMACROS
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <d3dcompiler.h>
#include <d3d11shader.h>

typedef HRESULT(WINAPI *PCompile)(LPCVOID, SIZE_T, LPCSTR, const D3D_SHADER_MACRO *, ID3DInclude *, LPCSTR, LPCSTR, UINT, UINT, ID3DBlob **, ID3DBlob **);
typedef HRESULT(WINAPI *PReflect)(LPCVOID, SIZE_T, REFIID, void **);
static const GUID IID_Refl = {0x8d536ca1, 0x0cca, 0x4956, {0xa8, 0x37, 0x78, 0x69, 0x63, 0x75, 0x55, 0x84}};

static PCompile pc; static PReflect pr;

/* Print every leaf of a cbuffer variable as name@absolute_offset (arrays: each element). */
static void dump_type(ID3D11ShaderReflectionType *t, const char *name, unsigned base, unsigned var_size) {
  D3D11_SHADER_TYPE_DESC td; t->lpVtbl->GetDesc(t, &td);
  unsigned n = td.Elements ? td.Elements : 1;
  unsigned stride = 0;
  if (td.Elements && td.Class == D3D_SVC_STRUCT) {
    /* top-level arrays: (n - 1) * S + last with last > S - 16, so S = round16(size) / n;
       nested struct arrays (var_size 0) are checked at element 0 only */
    if (var_size) stride = ((var_size + 15) / 16 * 16) / n; else n = 1;
  } else if (td.Elements) {
    /* element stride: registers per element */
    unsigned rows = td.Class == D3D_SVC_MATRIX_ROWS ? td.Rows : (td.Class == D3D_SVC_MATRIX_COLUMNS ? td.Columns : 1);
    stride = 16 * rows;
  }
  for (unsigned e = 0; e < n; e++) {
    char nm[512];
    if (td.Elements) snprintf(nm, sizeof nm, "%s[%u]", name, e); else snprintf(nm, sizeof nm, "%s", name);
    if (td.Class == D3D_SVC_STRUCT) {
      for (UINT m = 0; m < td.Members; m++) {
        ID3D11ShaderReflectionType *mt = t->lpVtbl->GetMemberTypeByIndex(t, m);
        D3D11_SHADER_TYPE_DESC md; mt->lpVtbl->GetDesc(mt, &md);
        const char *mn = t->lpVtbl->GetMemberTypeName(t, m);
        if (strncmp(mn, "_pion_pad", 9) == 0) continue;
        char sub[600]; snprintf(sub, sizeof sub, "%s.%s", nm, mn);
        dump_type(mt, sub, base + e * stride + md.Offset, 0);
      }
    } else {
      printf("    LEAF %s %u\n", nm, base + e * stride);
    }
  }
}

static int run(const char *src, size_t len, const char *entry, const char *target) {
  ID3DBlob *code = NULL, *err = NULL;
  UINT flags = D3DCOMPILE_PACK_MATRIX_COLUMN_MAJOR | D3DCOMPILE_ENABLE_STRICTNESS | D3DCOMPILE_OPTIMIZATION_LEVEL1;
  HRESULT hr = pc(src, len, NULL, NULL, NULL, entry, target, flags, 0, &code, &err);
  if (err) {
    printf("  [%s] messages:\n%.*s\n", target, (int)ID3D10Blob_GetBufferSize(err), (char *)ID3D10Blob_GetBufferPointer(err));
  }
  if (FAILED(hr) || !code) { printf("  [%s] FAIL hr=0x%08lx\n", target, (unsigned long)hr); return 1; }
  ID3D11ShaderReflection *r = NULL;
  hr = pr(ID3D10Blob_GetBufferPointer(code), ID3D10Blob_GetBufferSize(code), &IID_Refl, (void **)&r);
  if (FAILED(hr)) { printf("  [%s] reflect FAIL\n", target); return 1; }
  D3D11_SHADER_DESC sd; r->lpVtbl->GetDesc(r, &sd);
  printf("  [%s] OK instr=%u", target, sd.InstructionCount);
  for (UINT i = 0; i < sd.BoundResources; i++) {
    D3D11_SHADER_INPUT_BIND_DESC b; r->lpVtbl->GetResourceBindingDesc(r, i, &b);
    if (b.Type == D3D_SIT_CBUFFER) {
      ID3D11ShaderReflectionConstantBuffer *cb = r->lpVtbl->GetConstantBufferByName(r, b.Name);
      D3D11_SHADER_BUFFER_DESC cd; cb->lpVtbl->GetDesc(cb, &cd);
      printf(" cb:%s@b%u size=%u", b.Name, b.BindPoint, cd.Size);
      for (UINT v = 0; v < cd.Variables; v++) {
        ID3D11ShaderReflectionVariable *var = cb->lpVtbl->GetVariableByIndex(cb, v);
        D3D11_SHADER_VARIABLE_DESC vd; var->lpVtbl->GetDesc(var, &vd);
        printf(" %s@%u size=%u", vd.Name, vd.StartOffset, vd.Size);
      }
    } else {
      printf(" %s:%s@%u", b.Type == D3D_SIT_TEXTURE ? "t" : b.Type == D3D_SIT_SAMPLER ? "s" : "?", b.Name, b.BindPoint);
    }
  }
  for (UINT i = 0; i < sd.InputParameters; i++) {
    D3D11_SIGNATURE_PARAMETER_DESC p; r->lpVtbl->GetInputParameterDesc(r, i, &p);
    printf(" in:%s%u", p.SemanticName, p.SemanticIndex);
  }
  printf("\n");
  {
    for (UINT i = 0; i < sd.ConstantBuffers; i++) {
      ID3D11ShaderReflectionConstantBuffer *cb = r->lpVtbl->GetConstantBufferByIndex(r, i);
      D3D11_SHADER_BUFFER_DESC cd; cb->lpVtbl->GetDesc(cb, &cd);
      for (UINT v = 0; v < cd.Variables; v++) {
        ID3D11ShaderReflectionVariable *var = cb->lpVtbl->GetVariableByIndex(cb, v);
        D3D11_SHADER_VARIABLE_DESC vd; var->lpVtbl->GetDesc(var, &vd);
        dump_type(var->lpVtbl->GetType(var), vd.Name, vd.StartOffset, vd.Size);
      }
    }
  }
  return 0;
}

int main(int argc, char **argv) {
  HMODULE m = LoadLibraryA("d3dcompiler_47.dll");
  if (!m) { printf("no d3dcompiler_47.dll\n"); return 2; }
  pc = (PCompile)GetProcAddress(m, "D3DCompile");
  pr = (PReflect)GetProcAddress(m, "D3DReflect");
  int bad = 0;
  for (int i = 1; i < argc; i++) {
    FILE *f = fopen(argv[i], "rb"); if (!f) { printf("%s: open fail\n", argv[i]); bad++; continue; }
    fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    char *buf = malloc(n + 1); fread(buf, 1, n, f); buf[n] = 0; fclose(f);
    printf("%s\n", argv[i]);
    int b = run(buf, n, "vertex_main", "vs_4_0");
    b |= run(buf, n, "fragment_main", "ps_4_0");
    if (b) { printf("RESULT FAIL %s\n", argv[i]); bad++; } else printf("RESULT OK %s\n", argv[i]);
    free(buf);
  }
  printf("TOTAL bad=%d of %d\n", bad, argc - 1);
  return bad ? 1 : 0;
}
