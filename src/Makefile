# THE GILDED GLOAMING for the Commodore 16.  Needs 64tass, make and python3.
TAP = ../dist/gilded-gloaming.tap
PRG = ../dist/gilded-gloaming.prg
SRC = main.asm game.asm sound.asm
INC = build/chars.inc build/levels.inc build/tune.inc
all: $(TAP)
build/chars.inc: tools/gfx.py
	mkdir -p build && python3 tools/gfx.py build
build/levels.inc: tools/levels.py tools/pack.py
	mkdir -p build && python3 tools/levels.py build
build/tune.inc: tools/tune.py
	mkdir -p build && python3 tools/tune.py $@
build/game.bin: $(SRC) $(INC)
	64tass -q -Wall -Wno-shadow -Wno-optimize -b -o $@ -L build/game.lst -l build/game.lbl main.asm
build/game.lz: build/game.bin tools/pack.py
	python3 tools/pack.py build/game.bin $@
$(PRG): boot.asm build/game.lz
	mkdir -p ../dist && 64tass -q -Wall -o $@ boot.asm
$(TAP): $(PRG) tools/mktap.py
	python3 tools/mktap.py $(PRG) $@ "GILDED GLOAMING"
clean:
	rm -rf build
.PHONY: all clean
