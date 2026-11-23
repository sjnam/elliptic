# 타원 곡선 문학적 프로그램 빌드용 Makefile.
#
#   make            # tangle + 문서 조판
#   make tangle     # elliptic.gw -> elliptic.go, elliptic_test.go
#   make doc        # elliptic.pdf 조판 (한글이라 luatex)
#   make twill      # gtwill로 오른쪽 쪽마다 미니 색인을 단 책꼴 elliptic-twill.pdf 조판
#   make test       # go test ./...
#   make clean      # 생성물 삭제 (.gw 원본은 남김)
#
# 매크로(gwebmac.tex, kotexgweb.tex)는 설치된 texmf 트리에서 자동으로 찾는다.

GTANGLE ?= gtangle
GWEAVE  ?= gweave
GTWILL  ?= gtwill
REFSORT ?= gtwill-refsort
LUATEX  ?= luatex
WARNS   := 'Overfull\|Underfull\|Error\|Missing\|Undefined'

WSRC := elliptic.gw fp.gw poly.gw curve.gw divpoly.gw schoof.gw dlp.gw ecdsa.gw

.PHONY: all tangle doc twill test clean
.DEFAULT_GOAL := all

all: tangle doc

tangle: elliptic.go

elliptic.go: $(WSRC)
	$(GTANGLE) elliptic.gw

doc: elliptic.pdf

# 그림은 따로 만들 것이 없다. .gw 안에 적힌 MetaPost 코드를 luamplib 이
# 조판 중에 직접 그리므로 mpost 를 돌릴 일이 없다.
elliptic.pdf: $(WSRC)
	$(GWEAVE) elliptic.gw && luatex elliptic.tex </dev/null

# gtwill은 커누스의 CTWILL을 GWEB으로 옮긴 것이다: gtwill이 .tex와 .aux를 쓰고,
# TeX 첫 판이 미니 색인 항목을 .mref로 내놓으면 gtwill-refsort가 그것을 가나다순으로
# .smref에 갈무리하고, TeX 둘째 판이 그것을 읽어 미니 색인을 짠다. 묵은 .smref는
# 이제 없는 쪽을 가리키므로, 묵은 .pdf는 실패를 가리므로 첫 판 전에 지운다.
# gtwill도 gweave처럼 elliptic.tex를 쓰지만, 잡 이름을 elliptic-twill로 바꿔
# 조판하므로 .pdf·.log·.toc·.mref·.smref는 make doc의 것과 섞이지 않는다
# (elliptic.tex는 make doc이 늘 새로 쓴다). 자매 저장소 ../monkey의 make twill과
# 같은 짜임이다.
#
# 웹이 정의하지 않는 표준 라이브러리 이름의 뜻은 손으로 쓴 system.bux에 있고,
# gtwill이 저절로 읽는다. luatex이 치명적 오류로 죽으면 로그에는 소문자 `error'만
# 남아 WARNS에 걸리지 않으니, PDF가 생겼는지도 따로 본다. 뜻을 찾지 못한 미니 색인
# 항목은 ???로 찍히므로(\uninitialized) 그 수도 센다. 둘 다 0이어야 한다.
TWILL := $(LUATEX) --interaction=nonstopmode --jobname=elliptic-twill elliptic.tex >/dev/null

twill: elliptic-twill.pdf

elliptic-twill.pdf: $(WSRC) system.bux
	$(GTWILL) elliptic.gw >/dev/null
	@rm -f elliptic-twill.smref $@; $(TWILL); \
	  $(REFSORT) < elliptic-twill.mref > elliptic-twill.smref && $(TWILL); \
	  if [ -s $@ ]; then printf '%s: 조판 경고 %s개, ??? %s개\n' $@ \
	    `grep -ac $(WARNS) elliptic-twill.log` `grep -c '\\uninitialized' elliptic-twill.smref`; \
	  else echo "$@: 만들어지지 않았다(elliptic-twill.log를 볼 것)"; false; fi

test: tangle
	go test ./...

clean:
	rm -f elliptic.go elliptic_test.go
	rm -f elliptic.tex elliptic.log elliptic.toc elliptic.scn elliptic.idx
	rm -f elliptic.aux elliptic-twill.*  # make twill
