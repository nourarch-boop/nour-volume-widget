CC := gcc
CFLAGS := -O2 -Wall -Wextra -std=gnu11
LDFLAGS := -lpulse-simple -lpulse -lfftw3f -lm -lpthread
TARGET := ../contents/bin/soundbars-audio

all: $(TARGET)

$(TARGET): soundbars_audio.c
	@mkdir -p $(dir $(TARGET))
	$(CC) $(CFLAGS) -o $@ $< $(LDFLAGS)
	chmod +x $@

clean:
	rm -f $(TARGET)

.PHONY: all clean
