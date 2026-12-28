CC ?= cc
PKG_CONFIG ?= pkg-config
TARGET := fire4nix-launcher
SOURCE := fire4nix-launcher.c
BINDIR ?= /usr/bin
MODULES := wpe-webkit-2.0 wpe-platform-2.0 gio-unix-2.0

WPE_CFLAGS := $(shell $(PKG_CONFIG) --cflags $(MODULES))
WPE_LIBS := $(shell $(PKG_CONFIG) --libs $(MODULES))

.PHONY: all clean install

all: $(TARGET)

$(TARGET): $(SOURCE)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(WPE_CFLAGS) $(LDFLAGS) -o $@ $< $(WPE_LIBS)

install: $(TARGET)
	install -D -m 0755 $(TARGET) $(DESTDIR)$(BINDIR)/$(TARGET)

clean:
	rm -f $(TARGET)
