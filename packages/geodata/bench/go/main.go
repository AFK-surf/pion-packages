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
)

type geoPack struct {
	data          []byte
	geoipCount    int
	geoipOff      int
	geositeCount  int
	geositeOff    int
}

func u32(b []byte, off int) uint32 {
	return binary.LittleEndian.Uint32(b[off : off+4])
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

func openPack(input []byte) (*geoPack, error) {
	if len(input) < tgeoHeaderSize+tgeoDigestSize {
		return nil, errors.New("short")
	}
	data := make([]byte, len(input))
	copy(data, input)
	dataEnd := len(data) - tgeoDigestSize
	if string(data[:5]) != "TGEO\x02" || data[5] != 0 || binary.LittleEndian.Uint16(data[6:8]) != 2 {
		return nil, errors.New("header")
	}
	strBudget := dataEnd*2 + tgeoStrScanSlack
	if _, err := checkStr(data, dataEnd, u32(data, 8), u32(data, 12), &strBudget); err != nil {
		return nil, err
	}
	geoipCount := int(u32(data, 16))
	geoipOff := int(u32(data, 20))
	geositeCount := int(u32(data, 24))
	geositeOff := int(u32(data, 28))

	prevCode := ""
	for i := 0; i < geoipCount; i++ {
		base := geoipOff + i*tgeoGeoipEntrySize
		code, err := checkStr(data, dataEnd, u32(data, base), u32(data, base+4), &strBudget)
		if err != nil || code == "" || code != strings.ToUpper(code) || (i > 0 && code <= prevCode) {
			return nil, errors.New("geoip code")
		}
		prevCode = code
		v4Off := int(u32(data, base+8))
		v4Cnt := int(u32(data, base+12))
		var prevEnd uint32
		for j := 0; j < v4Cnt; j++ {
			r := v4Off + j*8
			s := u32(data, r)
			e := u32(data, r+4)
			if s > e || (j > 0 && (s <= prevEnd || s-prevEnd <= 1)) {
				return nil, errors.New("v4 order")
			}
			prevEnd = e
		}
	}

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

	sum := sha3.Sum384(data[:dataEnd])
	if !bytes.Equal(sum[:], data[dataEnd:]) {
		return nil, errors.New("digest")
	}
	return &geoPack{data: data, geoipCount: geoipCount, geoipOff: geoipOff, geositeCount: geositeCount, geositeOff: geositeOff}, nil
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
	off := int(u32(p.data, base+8))
	cnt := int(u32(p.data, base+12))
	lo, hi := 0, cnt-1
	for lo <= hi {
		mid := lo + (hi-lo)/2
		r := off + mid*8
		s := u32(p.data, r)
		e := u32(p.data, r+4)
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

func fnv1aStr(h uint32, s string) uint32 {
	for i := 0; i < len(s); i++ {
		h = (h ^ uint32(s[i])) * 16777619
	}
	return h
}

func main() {
	packPath := os.Getenv("GEODATA_PACK")
	if packPath == "" {
		packPath = "/tmp/geodata-bench/pack.tgeo"
	}
	raw, err := os.ReadFile(packPath)
	if err != nil {
		os.Exit(1)
	}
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
		offset := uint32((i * 2654435761) & 0x7FFFF)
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
