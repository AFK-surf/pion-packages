package main

import (
	"crypto"
	"crypto/aes"
	"crypto/cipher"
	"crypto/ecdh"
	"crypto/ecdsa"
	"crypto/ed25519"
	"crypto/elliptic"
	"crypto/hkdf"
	"crypto/hmac"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha1"
	"crypto/sha256"
	"crypto/sha512"
	"encoding/asn1"
	"encoding/hex"
	"fmt"
	"math/big"
	"os"

	"github.com/gtank/ristretto255"
	"golang.org/x/crypto/blake2s"
	"golang.org/x/crypto/chacha20poly1305"
	"golang.org/x/crypto/nacl/box"
	"golang.org/x/crypto/nacl/secretbox"
	"golang.org/x/crypto/pbkdf2"
	"golang.org/x/crypto/scrypt"
)

func makeBuf(n int) []byte {
	out := make([]byte, n)
	for i := 0; i < n; i++ {
		out[i] = byte((i*131 + 17) & 0xFF)
	}
	return out
}

func benchSha256() int {
	chunk := makeBuf(65536)
	h := sha256.New()
	for i := 0; i < 256; i++ {
		h.Write(chunk)
	}
	fmt.Printf("sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchSha1() int {
	chunk := makeBuf(65536)
	h := sha1.New()
	for i := 0; i < 256; i++ {
		h.Write(chunk)
	}
	fmt.Printf("sha1=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchSha512() int {
	chunk := makeBuf(65536)
	h := sha512.New()
	for i := 0; i < 256; i++ {
		h.Write(chunk)
	}
	fmt.Printf("sha512=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchHmac256() int {
	key := []byte("pion-crypto-bench-hmac-key-0123456789abcdef")
	msg := makeBuf(256)
	var acc [32]byte
	for i := 0; i < 50000; i++ {
		msg[0] = byte(i & 0xFF)
		msg[1] = byte((i >> 8) & 0xFF)
		m := hmac.New(sha256.New, key)
		m.Write(msg)
		mac := m.Sum(nil)
		for j := 0; j < 32; j++ {
			acc[j] ^= mac[j]
		}
	}
	fmt.Printf("hmac256_xor=%s\n", hex.EncodeToString(acc[:]))
	return 0
}

func benchEd25519() int {
	seed, err := hex.DecodeString("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60")
	if err != nil {
		return 1
	}
	priv := ed25519.NewKeyFromSeed(seed)
	pub := priv.Public().(ed25519.PublicKey)
	msg := makeBuf(128)
	h := sha256.New()
	okCount := 0
	for i := 0; i < 200; i++ {
		msg[0] = byte(i & 0xFF)
		msg[1] = byte((i >> 8) & 0xFF)
		sig := ed25519.Sign(priv, msg)
		if ed25519.Verify(pub, msg, sig) {
			okCount++
		}
		h.Write(sig)
	}
	fmt.Printf("ed25519_ok=%d\n", okCount)
	fmt.Printf("ed25519_sigs_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	if okCount == 200 {
		return 0
	}
	return 3
}

func benchX25519() int {
	k, err := hex.DecodeString("77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a")
	if err != nil {
		return 1
	}
	u, err := hex.DecodeString("de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f")
	if err != nil {
		return 1
	}
	curve := ecdh.X25519()
	h := sha256.New()
	for i := 0; i < 200; i++ {
		priv, err := curve.NewPrivateKey(k)
		if err != nil {
			return 2
		}
		pub, err := curve.NewPublicKey(u)
		if err != nil {
			return 2
		}
		shared, err := priv.ECDH(pub)
		if err != nil {
			return 2
		}
		h.Write(shared)
		u = k
		k = shared
	}
	fmt.Printf("x25519_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchHkdf256() int {
	salt := []byte("pion-crypto-bench-hkdf-salt-0123456789")
	ikm := makeBuf(32)
	info := "pion-crypto-bench-hkdf-info"
	var acc [64]byte
	for i := 0; i < 20000; i++ {
		ikm[0] = byte(i & 0xFF)
		ikm[1] = byte((i >> 8) & 0xFF)
		okm, err := hkdf.Key(sha256.New, ikm, salt, info, 64)
		if err != nil {
			return 1
		}
		for j := 0; j < 64; j++ {
			acc[j] ^= okm[j]
		}
	}
	fmt.Printf("hkdf256_xor=%s\n", hex.EncodeToString(acc[:]))
	return 0
}

func benchChaCha20() int {
	key, err := hex.DecodeString("808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
	if err != nil {
		return 1
	}
	nonce, err := hex.DecodeString("070000004041424344454647")
	if err != nil {
		return 1
	}
	aad := []byte("pion-crypto-bench-aead-aad")
	pt := makeBuf(65536)
	aead, err := chacha20poly1305.New(key)
	if err != nil {
		return 1
	}
	h := sha256.New()
	for i := 0; i < 64; i++ {
		nonce[0] = byte(i & 0xFF)
		sealed := aead.Seal(nil, nonce, pt, aad)
		opened, err := aead.Open(nil, nonce, sealed, aad)
		if err != nil || len(opened) != len(pt) {
			return 2
		}
		h.Write(sealed)
	}
	fmt.Printf("chacha20_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchP256() int {
	skBytes, err := hex.DecodeString("c9afa9d845ba75166b5c215767b1d6934e50c3db36e89b127b8a622b120f6721")
	if err != nil {
		return 1
	}
	curve := elliptic.P256()
	d := new(big.Int).SetBytes(skBytes)
	x, y := curve.ScalarBaseMult(skBytes)
	priv := &ecdsa.PrivateKey{
		PublicKey: ecdsa.PublicKey{Curve: curve, X: x, Y: y},
		D:         d,
	}
	msg := makeBuf(128)
	okCount := 0
	for i := 0; i < 50; i++ {
		msg[0] = byte(i & 0xFF)
		digest := sha256.Sum256(msg)
		r, s, err := ecdsa.Sign(rand.Reader, priv, digest[:])
		if err != nil {
			return 2
		}
		if ecdsa.Verify(&priv.PublicKey, digest[:], r, s) {
			okCount++
		}
	}
	fmt.Printf("p256_ok=%d\n", okCount)
	if okCount == 50 {
		return 0
	}
	return 3
}

func benchAes256Gcm() int {
	key, err := hex.DecodeString("808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
	if err != nil {
		return 1
	}
	nonce, err := hex.DecodeString("070000004041424344454647")
	if err != nil {
		return 1
	}
	aad := []byte("pion-crypto-bench-aead-aad")
	pt := makeBuf(65536)
	blk, err := aes.NewCipher(key)
	if err != nil {
		return 1
	}
	aead, err := cipher.NewGCM(blk)
	if err != nil {
		return 1
	}
	h := sha256.New()
	for i := 0; i < 1000; i++ {
		nonce[0] = byte(i & 0xFF)
		nonce[1] = byte((i >> 8) & 0xFF)
		sealed := aead.Seal(nil, nonce, pt, aad)
		opened, err := aead.Open(nil, nonce, sealed, aad)
		if err != nil || len(opened) != len(pt) {
			return 2
		}
		h.Write(sealed)
	}
	fmt.Printf("aes256gcm_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchAes256GcmSmall() int {
	key, err := hex.DecodeString("808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
	if err != nil {
		return 1
	}
	nonce, err := hex.DecodeString("070000004041424344454647")
	if err != nil {
		return 1
	}
	aad := []byte("pion-crypto-bench-small-aad")
	pt := makeBuf(256)
	blk, err := aes.NewCipher(key)
	if err != nil {
		return 1
	}
	aead, err := cipher.NewGCM(blk)
	if err != nil {
		return 1
	}
	h := sha256.New()
	for i := 0; i < 150000; i++ {
		nonce[0] = byte(i & 0xFF)
		nonce[1] = byte((i >> 8) & 0xFF)
		nonce[2] = byte((i >> 16) & 0xFF)
		sealed := aead.Seal(nil, nonce, pt, aad)
		opened, err := aead.Open(nil, nonce, sealed, aad)
		if err != nil || len(opened) != len(pt) {
			return 2
		}
		h.Write(sealed)
	}
	fmt.Printf("aes256gcm_small_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchP256Ecdh() int {
	sk, err := hex.DecodeString("c9afa9d845ba75166b5c215767b1d6934e50c3db36e89b127b8a622b120f6721")
	if err != nil {
		return 1
	}
	peerBytes, err := hex.DecodeString("04c4cfd4dc14471cbc23f68830495857689ad122d899cc9d9726ea006c335a5122bb97ce9aac19a7a577297ad2654c320a1fb909cc0088793a691495d9aae2de08")
	if err != nil {
		return 1
	}
	curve := ecdh.P256()
	h := sha256.New()
	for i := 0; i < 2000; i++ {
		sk[31] = byte((int(sk[31]) + 1) & 0xFF)
		priv, err := curve.NewPrivateKey(sk)
		if err != nil {
			return 2
		}
		pub, err := curve.NewPublicKey(peerBytes)
		if err != nil {
			return 2
		}
		shared, err := priv.ECDH(pub)
		if err != nil {
			return 2
		}
		h.Write(shared)
	}
	fmt.Printf("p256_ecdh_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func p256BenchKey() *ecdsa.PrivateKey {
	sk := sha256.Sum256([]byte("p256 bench"))
	priv, err := ecdsa.ParseRawPrivateKey(elliptic.P256(), sk[:])
	if err != nil {
		panic(err)
	}
	return priv
}

func benchP256Keygen() int {
	sk := sha256.Sum256([]byte("p256 bench"))
	h := sha256.New()
	for i := 0; i < 5000; i++ {
		sk[30], sk[31] = byte(i>>8), byte(i)
		priv, err := ecdh.P256().NewPrivateKey(sk[:])
		if err != nil {
			return 2
		}
		h.Write(priv.PublicKey().Bytes())
	}
	fmt.Printf("p256_keygen_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

// p256SignRaw is RFC 6979 ECDSA (a nil random source) as r || s.
func p256SignRaw(priv *ecdsa.PrivateKey, msg []byte) []byte {
	digest := sha256.Sum256(msg)
	der, err := priv.Sign(nil, digest[:], crypto.SHA256)
	if err != nil {
		panic(err)
	}
	var sig struct{ R, S *big.Int }
	if _, err := asn1.Unmarshal(der, &sig); err != nil {
		panic(err)
	}
	out := make([]byte, 64)
	sig.R.FillBytes(out[:32])
	sig.S.FillBytes(out[32:])
	return out
}

func benchP256Sign() int {
	priv := p256BenchKey()
	msg := makeBuf(128)
	h := sha256.New()
	for i := 0; i < 5000; i++ {
		msg[0], msg[1] = byte(i>>8), byte(i)
		h.Write(p256SignRaw(priv, msg))
	}
	fmt.Printf("p256_sign_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchP256Verify() int {
	priv := p256BenchKey()
	msg := makeBuf(128)
	var sigs [50][]byte
	for i := range sigs {
		msg[0] = byte(i)
		digest := sha256.Sum256(msg)
		der, err := priv.Sign(nil, digest[:], crypto.SHA256)
		if err != nil {
			return 3
		}
		sigs[i] = der
	}
	okCount := 0
	for i := 0; i < 5000; i++ {
		msg[0] = byte(i % 50)
		digest := sha256.Sum256(msg)
		if ecdsa.VerifyASN1(&priv.PublicKey, digest[:], sigs[i%50]) {
			okCount++
		}
	}
	fmt.Printf("p256_verify_ok=%d\n", okCount)
	return 0
}

func benchP256Validate() int {
	pubU, err := hex.DecodeString("04c4cfd4dc14471cbc23f68830495857689ad122d899cc9d9726ea006c335a5122bb97ce9aac19a7a577297ad2654c320a1fb909cc0088793a691495d9aae2de08")
	if err != nil {
		return 1
	}
	pubC, err := hex.DecodeString("02c4cfd4dc14471cbc23f68830495857689ad122d899cc9d9726ea006c335a5122")
	if err != nil {
		return 1
	}
	curveEcdh := ecdh.P256()
	curveEll := elliptic.P256()
	okCount := 0
	for i := 0; i < 20000; i++ {
		if _, err := curveEcdh.NewPublicKey(pubU); err == nil {
			okCount++
		}
		if x, _ := elliptic.UnmarshalCompressed(curveEll, pubC); x != nil {
			okCount++
		}
	}
	fmt.Printf("p256_validate_ok=%d\n", okCount)
	if okCount == 40000 {
		return 0
	}
	return 2
}

func benchPbkdf2Sha256() int {
	pass := []byte("pion-crypto-bench-pbkdf2-passphrase-2026!")
	salt := []byte("pion-crypto-bench-pbkdf2-salt-0123456789")
	dk := pbkdf2.Key(pass, salt, 500000, 32, sha256.New)
	fmt.Printf("pbkdf2_sha256=%s\n", hex.EncodeToString(dk))
	return 0
}

func benchScrypt() int {
	pass := []byte("pion-kdf-test-passphrase-2026!")
	salt, err := hex.DecodeString("0123456789abcdeffedcba9876543210")
	if err != nil {
		return 1
	}
	h := sha256.New()
	for i := 0; i < 4; i++ {
		salt[0] = byte(i & 0xFF)
		dk, err := scrypt.Key(pass, salt, 16384, 8, 1, 32)
		if err != nil {
			return 2
		}
		h.Write(dk)
	}
	fmt.Printf("scrypt_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

// ── v0.5.0 primitives ──

func benchBlake2s() int {
	chunk := makeBuf(65536)
	h, err := blake2s.New256(nil)
	if err != nil {
		return 1
	}
	for i := 0; i < 256; i++ {
		h.Write(chunk)
	}
	fmt.Printf("blake2s=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchSecretbox() int {
	var key [32]byte
	var nonce [24]byte
	for i := 0; i < 32; i++ {
		key[i] = byte(0x80 + i)
	}
	for i := 0; i < 24; i++ {
		nonce[i] = byte(0x40 + i)
	}
	pt := makeBuf(256)
	h := sha256.New()
	for i := 0; i < 150000; i++ {
		nonce[0] = byte(i & 0xFF)
		nonce[1] = byte((i >> 8) & 0xFF)
		nonce[2] = byte((i >> 16) & 0xFF)
		sealed := secretbox.Seal(nil, pt, &nonce, &key)
		opened, ok := secretbox.Open(nil, sealed, &nonce, &key)
		if !ok || len(opened) != len(pt) {
			return 2
		}
		h.Write(sealed)
	}
	fmt.Printf("secretbox_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchNaclBox() int {
	var aliceSk, bobPk, bobSk, alicePk [32]byte
	var nonce [24]byte
	a, _ := hex.DecodeString("77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a")
	b, _ := hex.DecodeString("de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f")
	c, _ := hex.DecodeString("5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb")
	d, _ := hex.DecodeString("8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a")
	copy(aliceSk[:], a)
	copy(bobPk[:], b)
	copy(bobSk[:], c)
	copy(alicePk[:], d)
	pt := makeBuf(256)
	h := sha256.New()
	for i := 0; i < 500; i++ {
		nonce[0] = byte(i & 0xFF)
		nonce[1] = byte((i >> 8) & 0xFF)
		sealed := box.Seal(nil, pt, &nonce, &bobPk, &aliceSk)
		opened, ok := box.Open(nil, sealed, &nonce, &alicePk, &bobSk)
		if !ok || len(opened) != len(pt) {
			return 2
		}
		h.Write(sealed)
	}
	fmt.Printf("nacl_box_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchXChaCha20() int {
	key, _ := hex.DecodeString("808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
	nonce, _ := hex.DecodeString("404142434445464748494a4b4c4d4e4f5051525354555657")
	aad := []byte("pion-crypto-bench-small-aad")
	pt := makeBuf(256)
	aead, err := chacha20poly1305.NewX(key)
	if err != nil {
		return 1
	}
	h := sha256.New()
	for i := 0; i < 150000; i++ {
		nonce[0] = byte(i & 0xFF)
		nonce[1] = byte((i >> 8) & 0xFF)
		nonce[2] = byte((i >> 16) & 0xFF)
		sealed := aead.Seal(nil, nonce, pt, aad)
		opened, err := aead.Open(nil, nonce, sealed, aad)
		if err != nil || len(opened) != len(pt) {
			return 2
		}
		h.Write(sealed)
	}
	fmt.Printf("xchacha20poly1305_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

// Same workload and output as aes256gcm_small, but through one cached AEAD sealing and opening
// in place in a reused buffer (the counterpart of crypto::Aes256GcmKey::{seal,open}_in_place).
func benchAes256GcmKeyInPlace() int {
	key, _ := hex.DecodeString("808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
	nonce, _ := hex.DecodeString("070000004041424344454647")
	aad := []byte("pion-crypto-bench-small-aad")
	pt := makeBuf(256)
	blk, err := aes.NewCipher(key)
	if err != nil {
		return 1
	}
	aead, err := cipher.NewGCM(blk)
	if err != nil {
		return 1
	}
	buf := make([]byte, 256+16)
	h := sha256.New()
	for i := 0; i < 150000; i++ {
		nonce[0] = byte(i & 0xFF)
		nonce[1] = byte((i >> 8) & 0xFF)
		nonce[2] = byte((i >> 16) & 0xFF)
		copy(buf, pt)
		sealed := aead.Seal(buf[:0], nonce, buf[:256], aad)
		h.Write(sealed)
		opened, err := aead.Open(buf[:0], nonce, buf[:272], aad)
		if err != nil || len(opened) != len(pt) {
			return 2
		}
	}
	fmt.Printf("aes256gcm_small_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchRsaPss() int {
	nb, _ := hex.DecodeString("00a2b451a07d0aa5f96e455671513550514a8a5b462ebef717094fa1fee82224e637f9746d3f7cafd31878d80325b6ef5a1700f65903b469429e89d6eac8845097b5ab393189db92512ed8a7711a1253facd20f79c15e8247f3d3e42e46e48c98e254a2fe9765313a03eff8f17e1a029397a1fa26a8dce26f490ed81299615d9814c22da610428e09c7d9658594266f5c021d0fceca08d945a12be82de4d1ece6b4c03145b5d3495d4ed5411eb878daf05fd7afc3e09ada0f1126422f590975a1969816f48698bcbba1b4d9cae79d460d8f9f85e7975005d9bc22c4e5ac0f7c1a45d12569a62807d3b9a02e5a530e773066f453d1f5b4c2e9cf7820283f742b9d5")
	sig, _ := hex.DecodeString("0658c68fe0895646056d9bca422a64fe48813b4e14f0c8c4122e56d345b6813dc6286ffde014617e351c7af0a0d2c0f285def79cb734e1e055a25fa6fddc1c07da17b4b235c637413b1849c24311fa72331f4c0458c364a4916de8619b884d7e37288fad12926fc091f4851686a04fd0a504dbce3db370663a6ea6128fea86c2ca94c63e0d34d7f2c845b5d71d9a5e544451f524a451acb85c49bba7864e0a34a48613a819caf3dfd0d510c940f1df21c3373915be1f3509a557fa4d5a4e9f273e85467961133e2482c0907386454228fb0246638616fc31bbb6fa7c2361b8035994eec69a923f4c0bb0ba8696dfe8b1400c2398d7b343fdf498b1116c8de602")
	msg, _ := hex.DecodeString("0000000000000000000000000000000000000000")
	pub := &rsa.PublicKey{N: new(big.Int).SetBytes(nb), E: 65537}
	ok := 0
	for i := 0; i < 2000; i++ {
		digest := sha256.Sum256(msg)
		if rsa.VerifyPSS(pub, crypto.SHA256, digest[:], sig, &rsa.PSSOptions{SaltLength: 32, Hash: crypto.SHA256}) == nil {
			ok++
		}
	}
	fmt.Printf("rsa_pss_sha256_ok=%d\n", ok)
	return 0
}

func benchP384Ecdh() int {
	sk, err := hex.DecodeString("6b9d3dad2e1b8c1c05b19875b6659f4de23c3b667bf297ba9aa47740787137d896d5724e4c70a825f872c9ea60d2edf5")
	if err != nil {
		return 1
	}
	peerBytes, err := hex.DecodeString("04c76f2283dda95cd49b0ed9e733d2904474e37216f124e13d2c9ab4cf01021c49ad9cabb3d0b97499aef2f0ab313fa02826bc1f83451b5c8962a75caff73588d4400a6296436154fb343c393e91048a6c7bcbadc83cd8a5f26feae883156f92a1")
	if err != nil {
		return 1
	}
	curve := ecdh.P384()
	h := sha256.New()
	for i := 0; i < 200; i++ {
		priv, err := curve.NewPrivateKey(sk)
		if err != nil {
			return 2
		}
		pub, err := curve.NewPublicKey(peerBytes)
		if err != nil {
			return 2
		}
		shared, err := priv.ECDH(pub)
		if err != nil {
			return 2
		}
		h.Write(shared)
	}
	fmt.Printf("%s\n", hex.EncodeToString(h.Sum(nil)))
	return 0
}

func benchAes256CbcEnc() int {
	key := make([]byte, 32)
	for i := range key {
		key[i] = byte((i*7 + 1) & 0xFF)
	}
	iv := make([]byte, 16)
	for i := range iv {
		iv[i] = byte((i*3 + 5) & 0xFF)
	}
	pt := make([]byte, 4096)
	for i := range pt {
		pt[i] = byte((i*13 + 2) & 0xFF)
	}
	var last []byte
	for r := 0; r < 200; r++ {
		blk, err := aes.NewCipher(key)
		if err != nil {
			return 1
		}
		padded := make([]byte, len(pt)+16)
		copy(padded, pt)
		for i := len(pt); i < len(padded); i++ {
			padded[i] = 16
		}
		out := make([]byte, len(padded))
		cipher.NewCBCEncrypter(blk, iv).CryptBlocks(out, padded)
		last = out
	}
	h := sha256.Sum256(last)
	fmt.Printf("aes256_cbc_enc=%x\n", h)
	return 0
}

func benchAes256CbcDec() int {
	key := make([]byte, 32)
	for i := range key {
		key[i] = byte((i*7 + 1) & 0xFF)
	}
	iv := make([]byte, 16)
	for i := range iv {
		iv[i] = byte((i*3 + 5) & 0xFF)
	}
	pt := make([]byte, 4096)
	for i := range pt {
		pt[i] = byte((i*13 + 2) & 0xFF)
	}
	blk0, _ := aes.NewCipher(key)
	padded := make([]byte, len(pt)+16)
	copy(padded, pt)
	for i := len(pt); i < len(padded); i++ {
		padded[i] = 16
	}
	ct := make([]byte, len(padded))
	cipher.NewCBCEncrypter(blk0, iv).CryptBlocks(ct, padded)
	var last []byte
	for r := 0; r < 200; r++ {
		blk, err := aes.NewCipher(key)
		if err != nil {
			return 1
		}
		out := make([]byte, len(ct))
		cipher.NewCBCDecrypter(blk, iv).CryptBlocks(out, ct)
		pad := int(out[len(out)-1])
		last = out[:len(out)-pad]
	}
	h := sha256.Sum256(last)
	fmt.Printf("aes256_cbc_dec=%x\n", h)
	return 0
}

func main() {
	mode := "sha256"
	if len(os.Args) > 1 {
		mode = os.Args[1]
	}
	switch mode {
	case "sha256":
		os.Exit(benchSha256())
	case "sha1":
		os.Exit(benchSha1())
	case "sha512":
		os.Exit(benchSha512())
	case "hmac256":
		os.Exit(benchHmac256())
	case "ed25519":
		os.Exit(benchEd25519())
	case "x25519":
		os.Exit(benchX25519())
	case "hkdf256":
		os.Exit(benchHkdf256())
	case "chacha20":
		os.Exit(benchChaCha20())
	case "p256":
		os.Exit(benchP256())
	case "aes256gcm":
		os.Exit(benchAes256Gcm())
	case "aes256gcm_small":
		os.Exit(benchAes256GcmSmall())
	case "p256_keygen":
		os.Exit(benchP256Keygen())
	case "p256_sign":
		os.Exit(benchP256Sign())
	case "p256_verify":
		os.Exit(benchP256Verify())
	case "p256_ecdh":
		os.Exit(benchP256Ecdh())
	case "p256_validate":
		os.Exit(benchP256Validate())
	case "pbkdf2_sha256":
		os.Exit(benchPbkdf2Sha256())
	case "scrypt":
		os.Exit(benchScrypt())
	case "blake2s":
		os.Exit(benchBlake2s())
	case "secretbox":
		os.Exit(benchSecretbox())
	case "nacl_box":
		os.Exit(benchNaclBox())
	case "xchacha20":
		os.Exit(benchXChaCha20())
	case "aes256gcm_key_inplace":
		os.Exit(benchAes256GcmKeyInPlace())
	case "rsa_pss":
		os.Exit(benchRsaPss())
	case "p384_ecdh":
		os.Exit(benchP384Ecdh())
	case "aes256_cbc_enc":
		os.Exit(benchAes256CbcEnc())
	case "aes256_cbc_dec":
		os.Exit(benchAes256CbcDec())
	case "ristretto255":
		os.Exit(benchRistretto255())
	default:
		fmt.Println("usage: crypto_bench_go [sha256|sha512|hmac256|ed25519|x25519|hkdf256|chacha20|p256|aes256gcm|aes256gcm_small|p256_ecdh|p256_validate|pbkdf2_sha256|scrypt|blake2s|secretbox|nacl_box|xchacha20|aes256gcm_key_inplace|rsa_pss|p384_ecdh|aes256_cbc_enc|aes256_cbc_dec|ristretto255]")
		os.Exit(1)
	}
}

// expandMessageXmdSha512 is RFC 9380 §5.3.1 expand_message_xmd with SHA-512 (the Go standard library has none).
func expandMessageXmdSha512(msg, dst []byte, n int) []byte {
	if len(dst) > 255 {
		h := sha512.Sum512(append([]byte("H2C-OVERSIZE-DST-"), dst...))
		dst = h[:]
	}
	dstPrime := append(append([]byte{}, dst...), byte(len(dst)))
	ell := (n + 63) / 64
	h := sha512.New()
	h.Write(make([]byte, 128))
	h.Write(msg)
	h.Write([]byte{byte(n >> 8), byte(n), 0})
	h.Write(dstPrime)
	b0 := h.Sum(nil)
	out := make([]byte, 0, ell*64)
	prev := make([]byte, 64)
	mixed := make([]byte, 64)
	for i := 1; i <= ell; i++ {
		for j := range mixed {
			mixed[j] = b0[j] ^ prev[j]
		}
		h.Reset()
		h.Write(mixed)
		h.Write([]byte{byte(i)})
		h.Write(dstPrime)
		prev = h.Sum(nil)
		out = append(out, prev...)
	}
	return out[:n]
}

// benchRistretto255 mirrors the Pion `ristretto255` mode with github.com/gtank/ristretto255 (filippo.io/edwards25519):
// hash_to_ristretto255, a wide scalar reduction, constant-time [k]P and [k]B, encode, decode, add.
func benchRistretto255() int {
	dst := []byte("crypto-bench-ristretto255")
	msg := makeBuf(64)
	h := sha256.New()
	okCount := 0
	for i := 0; i < 200; i++ {
		msg[0] = byte(i & 0xFF)
		msg[1] = byte((i >> 8) & 0xFF)
		p, err := ristretto255.NewIdentityElement().SetUniformBytes(expandMessageXmdSha512(msg, dst, 64))
		if err != nil {
			return 1
		}
		wide := sha512.Sum512(msg)
		k, err := ristretto255.NewScalar().SetUniformBytes(wide[:])
		if err != nil {
			return 2
		}
		q := ristretto255.NewIdentityElement().ScalarMult(k, p)
		r := ristretto255.NewIdentityElement().ScalarBaseMult(k)
		enc := q.Bytes()
		d, err := ristretto255.NewIdentityElement().SetCanonicalBytes(enc)
		if err == nil {
			okCount++
			h.Write(enc)
			h.Write(r.Bytes())
			h.Write(ristretto255.NewIdentityElement().Add(d, r).Bytes())
		}
	}
	fmt.Printf("ristretto255_ok=%d\n", okCount)
	fmt.Printf("ristretto255_sha256=%s\n", hex.EncodeToString(h.Sum(nil)))
	if okCount == 200 {
		return 0
	}
	return 5
}
