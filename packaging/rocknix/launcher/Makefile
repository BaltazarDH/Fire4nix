CC ?= cc
PKG_CONFIG ?= pkg-config
TARGET := fire4nix-launcher
SOURCE := fire4nix-launcher.c
MODULE := wpe-webkit-2.0

WPE_CFLAGS := $(shell $(PKG_CONFIG) --cflags $(MODULE))
WPE_LIBS := $(shell $(PKG_CONFIG) --libs $(MODULE))

.PHONY: all clean install

all: $(TARGET)

$(TARGET): $(SOURCE)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(WPE_CFLAGS) $(LDFLAGS) -o $@ $< $(WPE_LIBS)

install: $(TARGET)
	install -D -m 0755 $(TARGET) $(DESTDIR)/usr/bin/$(TARGET)

clean:
	rm -f $(TARGET)
