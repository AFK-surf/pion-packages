package main

import (
	"bytes"
	"crypto/sha3"
	"encoding/binary"
	"errors"
	"fmt"
	"os"
	"sort"
	"strings"
	"unicode/utf8"
)

const (
	tgeoDigestSize       = 48
	tgeoHeaderSize       = 32
	tgeoGeoipEntrySize   = 24
	tgeoGeositeEntrySize = 20
	tgeoGeositeRecSize   = 16
	tgeoStrScanSlack     = 1048576
	tgeoMaxExtractBytes  = 16777216

	tasnHeaderSize  = 32
	tasnDigestSize  = 48
	tasnMaxSize     = 25165824
	tasnMaxProvLen  = 1024
	tasnMaxV4Count  = 2000000
	tasnMaxV6Count  = 1000000
)

type geoPack struct {
	data         []byte
	version      int
	geoipCount   int
	geoipOff     int
	geositeCount int
	geositeOff   int
}

type asnPack struct {
	data  []byte
	v4Off int
	v4Len int
	v6Off int
	v6Len int
}

func u32(b []byte, off int) uint32 {
	return binary.LittleEndian.Uint32(b[off : off+4])
}

func u64(b []byte, off int) uint64 {
	return binary.LittleEndian.Uint64(b[off : off+8])
}

func cmpU128(aHi, aLo, bHi, bLo uint64) int {
	if aHi < bHi {
		return -1
	}
	if aHi > bHi {
		return 1
	}
	if aLo < bLo {
		return -1
	}
	if aLo > bLo {
		return 1
	}
	return 0
}

func checkStr(data []byte, dataEnd int, off, length uint32, budget *int) (string, error) {
	o := int(off)
	l := int(length)
	if o < 0 || l < 0 || o > dataEnd || l > dataEnd-o {
		return "", errors.New("oob")
	}
	if l > *budget {
		return "", errors.New("str budget")
	}
	*budget -= l
	s := data[o : o+l]
	if bytes.IndexByte(s, 0) >= 0 || !utf8.Valid(s) {
		return "", errors.New("utf8")
	}
	return string(s), nil
}

func validateGeoIPTable(data []byte, dataEnd, geoipOff, geoipCount int, strBudget *int) error {
	if geoipCount < 0 || geoipCount*tgeoGeoipEntrySize > dataEnd-geoipOff {
		return errors.New("geoip oob")
	}
	prevCode := ""
	for i := 0; i < geoipCount; i++ {
		base := geoipOff + i*tgeoGeoipEntrySize
		code, err := checkStr(data, dataEnd, u32(data, base), u32(data, base+4), strBudget)
		if err != nil || code == "" || code != strings.ToUpper(code) || (i > 0 && code <= prevCode) {
			return errors.New("geoip code")
		}
		prevCode = code
		v4Off := int(u32(data, base+8))
		v4Cnt := int(u32(data, base+12))
		if v4Off < 0 || v4Cnt < 0 || v4Cnt*8 > dataEnd-v4Off {
			return errors.New("v4 oob")
		}
		var prevEnd uint32
		for j := 0; j < v4Cnt; j++ {
			r := v4Off + j*8
			s := u32(data, r)
			e := u32(data, r+4)
			if s > e || (j > 0 && (s <= prevEnd || s-prevEnd <= 1)) {
				return errors.New("v4 order")
			}
			prevEnd = e
		}
		v6Off := int(u32(data, base+16))
		v6Cnt := int(u32(data, base+20))
		if v6Off < 0 || v6Cnt < 0 || v6Cnt*32 > dataEnd-v6Off {
			return errors.New("v6 oob")
		}
		var prevEHi, prevELo uint64
		for j := 0; j < v6Cnt; j++ {
			r := v6Off + j*32
			sHi, sLo := u64(data, r), u64(data, r+8)
			eHi, eLo := u64(data, r+16), u64(data, r+24)
			if cmpU128(sHi, sLo, eHi, eLo) > 0 {
				return errors.New("v6 inverted")
			}
			if j > 0 {
				if cmpU128(sHi, sLo, prevEHi, prevELo) <= 0 {
					return errors.New("v6 overlap")
				}
				nextLo := prevELo + 1
				nextHi := prevEHi
				if nextLo == 0 {
					nextHi++
				}
				if cmpU128(sHi, sLo, nextHi, nextLo) == 0 {
					return errors.New("v6 unmerged")
				}
			}
			prevEHi, prevELo = eHi, eLo
		}
	}
	return nil
}

func openValidated(data []byte, includeGeosite, verifyDigest bool) (*geoPack, error) {
	if len(data) < tgeoHeaderSize+tgeoDigestSize {
		return nil, errors.New("short")
	}
	dataEnd := len(data) - tgeoDigestSize
	ver := int(binary.LittleEndian.Uint16(data[6:8]))
	if string(data[:5]) != "TGEO\x02" || data[5] != 0 || ver != 2 {
		return nil, errors.New("header")
	}
	strBudget := dataEnd + tgeoStrScanSlack
	if _, err := checkStr(data, dataEnd, u32(data, 8), u32(data, 12), &strBudget); err != nil {
		return nil, err
	}
	geoipCount := int(u32(data, 16))
	geoipOff := int(u32(data, 20))
	if err := validateGeoIPTable(data, dataEnd, geoipOff, geoipCount, &strBudget); err != nil {
		return nil, err
	}
	geositeCount := 0
	geositeOff := 0
	if includeGeosite {
		geositeCount = int(u32(data, 24))
		geositeOff = int(u32(data, 28))
		prevCat := ""
		for i := 0; i < geositeCount; i++ {
			base := geositeOff + i*tgeoGeositeEntrySize
			cat, err := checkStr(data, dataEnd, u32(data, base), u32(data, base+4), &strBudget)
			if err != nil || cat == "" || cat != strings.ToLower(cat) || (i > 0 && cat <= prevCat) {
				return nil, errors.New("geosite cat")
			}
			prevCat = cat
			recOff := int(u32(data, base+8))
			recCnt := int(u32(data, base+12))
			for j := 0; j < recCnt; j++ {
				r := recOff + j*tgeoGeositeRecSize
				if data[r] > 3 {
					return nil, errors.New("kind")
				}
				if _, err := checkStr(data, dataEnd, u32(data, r+4), u32(data, r+8), &strBudget); err != nil {
					return nil, err
				}
				ac := int(data[r+1])
				if ac > 0 {
					ao := int(u32(data, r+12))
					for k := 0; k < ac; k++ {
						p := ao + k*8
						if _, err := checkStr(data, dataEnd, u32(data, p), u32(data, p+4), &strBudget); err != nil {
							return nil, err
						}
					}
				}
			}
		}
	}
	if verifyDigest {
		sum := sha3.Sum384(data[:dataEnd])
		if !bytes.Equal(sum[:], data[dataEnd:]) {
			return nil, errors.New("digest")
		}
	}
	return &geoPack{
		data:         data,
		version:      ver,
		geoipCount:   geoipCount,
		geoipOff:     geoipOff,
		geositeCount: geositeCount,
		geositeOff:   geositeOff,
	}, nil
}

func openPack(input []byte) (*geoPack, error) {
	data := make([]byte, len(input))
	copy(data, input)
	return openValidated(data, true, true)
}

func openGeoIPBorrowed(data []byte, verifyDigest bool) (*geoPack, error) {
	return openValidated(data, false, verifyDigest)
}

func containsV4Slice(data []byte, off, cnt int, ip uint32) bool {
	if cnt <= 0 {
		return false
	}
	if ip < u32(data, off) {
		return false
	}
	if ip > u32(data, off+(cnt-1)*8+4) {
		return false
	}
	if cnt == 1 {
		return true
	}
	lo, hi := 0, cnt-1
	for lo <= hi {
		mid := lo + (hi-lo)/2
		r := off + mid*8
		s := u32(data, r)
		e := u32(data, r+4)
		if ip < s {
			hi = mid - 1
		} else if ip > e {
			lo = mid + 1
		} else {
			return true
		}
	}
	return false
}

func containsV6Slice(data []byte, off, cnt int, hi, lo uint64) bool {
	if cnt <= 0 {
		return false
	}
	if cmpU128(hi, lo, u64(data, off), u64(data, off+8)) < 0 {
		return false
	}
	lastR := off + (cnt-1)*32
	if cmpU128(hi, lo, u64(data, lastR+16), u64(data, lastR+24)) > 0 {
		return false
	}
	if cnt == 1 {
		return true
	}
	low, high := 0, cnt-1
	for low <= high {
		mid := low + (high-low)/2
		r := off + mid*32
		if cmpU128(hi, lo, u64(data, r), u64(data, r+8)) < 0 {
			high = mid - 1
		} else if cmpU128(hi, lo, u64(data, r+16), u64(data, r+24)) > 0 {
			low = mid + 1
		} else {
			return true
		}
	}
	return false
}

func isASCIIAlpha2(data []byte, off, length int) bool {
	if length != 2 {
		return false
	}
	b0, b1 := data[off], data[off+1]
	return b0 >= 'A' && b0 <= 'Z' && b1 >= 'A' && b1 <= 'Z'
}

func (p *geoPack) lookupV4(code string, ip uint32) bool {
	idx := sort.Search(p.geoipCount, func(i int) bool {
		base := p.geoipOff + i*tgeoGeoipEntrySize
		o := int(u32(p.data, base))
		l := int(u32(p.data, base+4))
		return string(p.data[o:o+l]) >= code
	})
	if idx >= p.geoipCount {
		return false
	}
	base := p.geoipOff + idx*tgeoGeoipEntrySize
	o := int(u32(p.data, base))
	l := int(u32(p.data, base+4))
	if string(p.data[o:o+l]) != code {
		return false
	}
	return containsV4Slice(p.data, int(u32(p.data, base+8)), int(u32(p.data, base+12)), ip)
}

func (p *geoPack) reverseLookupV4(ip uint32, alpha2Only bool) (string, bool) {
	for i := 0; i < p.geoipCount; i++ {
		base := p.geoipOff + i*tgeoGeoipEntrySize
		co := int(u32(p.data, base))
		cl := int(u32(p.data, base+4))
		if alpha2Only && !isASCIIAlpha2(p.data, co, cl) {
			continue
		}
		if containsV4Slice(p.data, int(u32(p.data, base+8)), int(u32(p.data, base+12)), ip) {
			return string(p.data[co : co+cl]), true
		}
	}
	return "", false
}

func (p *geoPack) reverseLookupV6(hi, lo uint64, alpha2Only bool) (string, bool) {
	for i := 0; i < p.geoipCount; i++ {
		base := p.geoipOff + i*tgeoGeoipEntrySize
		co := int(u32(p.data, base))
		cl := int(u32(p.data, base+4))
		if alpha2Only && !isASCIIAlpha2(p.data, co, cl) {
			continue
		}
		if containsV6Slice(p.data, int(u32(p.data, base+16)), int(u32(p.data, base+20)), hi, lo) {
			return string(p.data[co : co+cl]), true
		}
	}
	return "", false
}

func (p *geoPack) extractGeosite(cat, reqAttr string) ([]string, error) {
	idx := sort.Search(p.geositeCount, func(i int) bool {
		base := p.geositeOff + i*tgeoGeositeEntrySize
		o := int(u32(p.data, base))
		l := int(u32(p.data, base+4))
		return string(p.data[o:o+l]) >= cat
	})
	if idx >= p.geositeCount {
		return nil, errors.New("missing cat")
	}
	base := p.geositeOff + idx*tgeoGeositeEntrySize
	recOff := int(u32(p.data, base+8))
	recCnt := int(u32(p.data, base+12))
	out := make([]string, 0, recCnt)
	emitted := 0
	for j := 0; j < recCnt; j++ {
		r := recOff + j*tgeoGeositeRecSize
		ac := int(p.data[r+1])
		vo := int(u32(p.data, r+4))
		vl := int(u32(p.data, r+8))
		if vl > tgeoMaxExtractBytes-emitted {
			return nil, errors.New("extract budget")
		}
		emitted += vl
		val := string(p.data[vo : vo+vl])
		matched := false
		if ac > 0 {
			ao := int(u32(p.data, r+12))
			for k := 0; k < ac; k++ {
				q := ao + k*8
				so := int(u32(p.data, q))
				sl := int(u32(p.data, q+4))
				if sl > tgeoMaxExtractBytes-emitted {
					return nil, errors.New("extract budget")
				}
				emitted += sl
				if strings.ToLower(string(p.data[so:so+sl])) == reqAttr {
					matched = true
				}
			}
		}
		if matched {
			out = append(out, val)
		}
	}
	return out, nil
}

func openAsnBorrowed(data []byte, verifyDigest bool) (*asnPack, error) {
	total := int64(len(data))
	if total < tasnHeaderSize+tasnDigestSize || total > tasnMaxSize {
		return nil, errors.New("size")
	}
	dataEnd := total - tasnDigestSize
	if string(data[:4]) != "TASN" || data[4] != 1 || data[5] != 0 || data[6] != 0 || data[7] != 0 {
		return nil, errors.New("header")
	}
	v4Off := int64(u32(data, 8))
	v4Cnt := int64(u32(data, 12))
	v6Off := int64(u32(data, 16))
	v6Cnt := int64(u32(data, 20))
	provOff := int64(u32(data, 24))
	provLen := int64(u32(data, 28))
	if v4Cnt > tasnMaxV4Count || v6Cnt > tasnMaxV6Count || provLen > tasnMaxProvLen {
		return nil, errors.New("limit")
	}
	v4End := v4Off + v4Cnt*8
	v6End := v6Off + v6Cnt*20
	provEnd := provOff + provLen
	if v4Off != tasnHeaderSize || v4End != v6Off || v6End != provOff || provEnd != dataEnd {
		return nil, errors.New("layout")
	}
	v4O, v4L := int(v4Off), int(v4Cnt)
	v6O, v6L := int(v6Off), int(v6Cnt)
	var prev4 uint32
	for i := 0; i < v4L; i++ {
		s := u32(data, v4O+i*8)
		if i > 0 && s <= prev4 {
			return nil, errors.New("v4 order")
		}
		prev4 = s
	}
	var prev6Hi, prev6Lo uint64
	for i := 0; i < v6L; i++ {
		r := v6O + i*20
		sHi, sLo := u64(data, r), u64(data, r+8)
		if i > 0 && cmpU128(sHi, sLo, prev6Hi, prev6Lo) <= 0 {
			return nil, errors.New("v6 order")
		}
		prev6Hi, prev6Lo = sHi, sLo
	}
	prov := data[provOff:provEnd]
	if bytes.IndexByte(prov, 0) >= 0 || !utf8.Valid(prov) {
		return nil, errors.New("utf8")
	}
	if verifyDigest {
		sum := sha3.Sum384(data[:dataEnd])
		if !bytes.Equal(sum[:], data[dataEnd:]) {
			return nil, errors.New("digest")
		}
	}
	return &asnPack{data: data, v4Off: v4O, v4Len: v4L, v6Off: v6O, v6Len: v6L}, nil
}

func (p *asnPack) lookupV4(ip uint32) uint32 {
	if p.v4Len <= 0 || ip < u32(p.data, p.v4Off) {
		return 0
	}
	lo, hi := 0, p.v4Len
	for lo < hi {
		mid := lo + (hi-lo)/2
		if u32(p.data, p.v4Off+mid*8) <= ip {
			lo = mid + 1
		} else {
			hi = mid
		}
	}
	return u32(p.data, p.v4Off+(lo-1)*8+4)
}

func (p *asnPack) lookupV6(hi, lo uint64) uint32 {
	if p.v6Len <= 0 || cmpU128(hi, lo, u64(p.data, p.v6Off), u64(p.data, p.v6Off+8)) < 0 {
		return 0
	}
	low, high := 0, p.v6Len
	for low < high {
		mid := low + (high-low)/2
		r := p.v6Off + mid*20
		if cmpU128(u64(p.data, r), u64(p.data, r+8), hi, lo) <= 0 {
			low = mid + 1
		} else {
			high = mid
		}
	}
	return u32(p.data, p.v6Off+(low-1)*20+16)
}

func fnv1aStr(h uint32, s string) uint32 {
	for i := 0; i < len(s); i++ {
		h = (h ^ uint32(s[i])) * 16777619
	}
	return h
}

func main() {
	mode := os.Getenv("GEODATA_MODE")
	if mode == "" {
		mode = "combined"
	}

	if mode == "asn_open_verified" || mode == "asn_open_unverified" || mode == "asn_lookup_v4" || mode == "asn_lookup_v6" {
		asnPath := os.Getenv("GEODATA_ASN_PACK")
		if asnPath == "" {
			asnPath = "/tmp/geodata-bench/pack.tasn"
		}
		asnRaw, err := os.ReadFile(asnPath)
		if err != nil {
			os.Exit(1)
		}
		switch mode {
		case "asn_open_verified":
			ok := 0
			var checksum uint32 = 2166136261
			for i := 0; i < 100; i++ {
				p, err := openAsnBorrowed(asnRaw, true)
				if err != nil {
					os.Exit(2)
				}
				ok++
				checksum = (checksum ^ uint32(p.v4Len+p.v6Len)) * 16777619
			}
			fmt.Printf("mode=asn_open_borrowed verify=true ok=%d checksum=%d\n", ok, checksum)
		case "asn_open_unverified":
			ok := 0
			var checksum uint32 = 2166136261
			for i := 0; i < 500; i++ {
				p, err := openAsnBorrowed(asnRaw, false)
				if err != nil {
					os.Exit(2)
				}
				ok++
				checksum = (checksum ^ uint32(p.v4Len+p.v6Len)) * 16777619
			}
			fmt.Printf("mode=asn_open_borrowed verify=false ok=%d checksum=%d\n", ok, checksum)
		case "asn_lookup_v4":
			pack, err := openAsnBorrowed(asnRaw, false)
			if err != nil {
				os.Exit(2)
			}
			hits := 0
			var checksum uint32 = 2166136261
			for i := 0; i < 500000; i++ {
				h := uint32(i) * 0x9E3779B1
				ip := uint32(0x01000000) + (h & 0x1FFFFFFF)
				asn := pack.lookupV4(ip)
				if asn != 0 {
					hits++
					checksum = (checksum ^ asn) * 16777619
				}
			}
			fmt.Printf("mode=asn_lookup_v4 hits=%d checksum=%d\n", hits, checksum)
		case "asn_lookup_v6":
			pack, err := openAsnBorrowed(asnRaw, false)
			if err != nil {
				os.Exit(2)
			}
			hits := 0
			var checksum uint32 = 2166136261
			for i := 0; i < 500000; i++ {
				h := uint64(i) * 0x9E3779B97F4A7C15
				hi := uint64(0x2001000000000000) + ((h >> 32) & 0x3FFF)
				lo := h
				asn := pack.lookupV6(hi, lo)
				if asn != 0 {
					hits++
					checksum = (checksum ^ asn) * 16777619
				}
			}
			fmt.Printf("mode=asn_lookup_v6 hits=%d checksum=%d\n", hits, checksum)
		}
		return
	}

	packPath := os.Getenv("GEODATA_PACK")
	if packPath == "" {
		packPath = "/tmp/geodata-bench/pack.tgeo"
	}
	raw, err := os.ReadFile(packPath)
	if err != nil {
		os.Exit(1)
	}

	switch mode {
	case "open_geoip_verified":
		ok := 0
		var checksum uint32 = 2166136261
		for i := 0; i < 100; i++ {
			p, err := openGeoIPBorrowed(raw, true)
			if err != nil {
				os.Exit(2)
			}
			ok++
			checksum = (checksum ^ uint32(p.version)) * 16777619
		}
		fmt.Printf("mode=open_geoip_borrowed verify=true ok=%d checksum=%d\n", ok, checksum)
	case "open_geoip_unverified":
		ok := 0
		var checksum uint32 = 2166136261
		for i := 0; i < 500; i++ {
			p, err := openGeoIPBorrowed(raw, false)
			if err != nil {
				os.Exit(2)
			}
			ok++
			checksum = (checksum ^ uint32(p.version)) * 16777619
		}
		fmt.Printf("mode=open_geoip_borrowed verify=false ok=%d checksum=%d\n", ok, checksum)
	case "reverse_lookup_v4":
		pack, err := openGeoIPBorrowed(raw, false)
		if err != nil {
			os.Exit(2)
		}
		hits := 0
		var checksum uint32 = 2166136261
		for i := 0; i < 200000; i++ {
			slot := i % 10
			var ip uint32
			if slot < 8 {
				base := uint32((slot+1)*16) << 24
				offset := (uint32(i) * 0x9E3779B1) & 0x7FFFF
				ip = base + offset
			} else if slot == 8 {
				ip = 0xC6120000 + ((uint32(i) * 0x9E3779B1) & 0x1FFFF)
			} else {
				ip = 0xF0000000 + ((uint32(i) * 0x9E3779B1) & 0x7FFFF)
			}
			if code, ok := pack.reverseLookupV4(ip, true); ok {
				hits++
				checksum = fnv1aStr((checksum^ip)*16777619, code)
			}
		}
		fmt.Printf("mode=reverse_lookup_v4 hits=%d checksum=%d\n", hits, checksum)
	case "reverse_lookup_v6":
		pack, err := openGeoIPBorrowed(raw, false)
		if err != nil {
			os.Exit(2)
		}
		hits := 0
		var checksum uint32 = 2166136261
		for i := 0; i < 200000; i++ {
			slot := i % 10
			h := uint64(i) * 0x9E3779B97F4A7C15
			var hi uint64
			if slot < 8 {
				baseHi := uint64(0x2001000000000000) + (uint64(slot) << 40)
				hi = baseHi + ((h >> 32) & 0x3FF)
			} else if slot == 8 {
				hi = 0xFC00000000000000 + ((h >> 32) & 0xFF)
			} else {
				hi = 0xFE80000000000000 + ((h >> 32) & 0x3FF)
			}
			lo := h
			if code, ok := pack.reverseLookupV6(hi, lo, true); ok {
				hits++
				checksum = fnv1aStr((checksum^uint32(hi&0xFFFFFFFF))*16777619, code)
			}
		}
		fmt.Printf("mode=reverse_lookup_v6 hits=%d checksum=%d\n", hits, checksum)
	default:
		openOK := 0
		var pack *geoPack
		for i := 0; i < 25; i++ {
			p, err := openPack(raw)
			if err != nil {
				os.Exit(2)
			}
			openOK++
			pack = p
		}
		countries := []string{"AU", "CN", "DE", "GB", "JP", "KR", "SG", "US"}
		hits := 0
		var checksum uint32 = 2166136261
		for i := 0; i < 400000; i++ {
			ci := i & 7
			base := uint32((ci+1)*16) << 24
			offset := (uint32(i) * 0x9E3779B1) & 0x7FFFF
			ip := base + offset
			if pack.lookupV4(countries[ci], ip) {
				hits++
				checksum = (checksum ^ ip) * 16777619
			}
		}
		extractTotal := 0
		for i := 0; i < 20; i++ {
			e1, err := pack.extractGeosite("cat3", "cn")
			if err != nil {
				os.Exit(4)
			}
			for _, v := range e1 {
				extractTotal++
				checksum = fnv1aStr(checksum, v)
			}
			e2, err := pack.extractGeosite("cat7", "!cn")
			if err != nil {
				os.Exit(5)
			}
			for _, v := range e2 {
				extractTotal++
				checksum = fnv1aStr(checksum, v)
			}
		}
		fmt.Printf("open_ok=%d hits=%d extract=%d checksum=%d\n", openOK, hits, extractTotal, checksum)
	}
}
