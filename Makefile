AS      := aarch64-linux-gnu-as
LD      := aarch64-linux-gnu-ld
QEMU    := qemu-aarch64

ASFLAGS := -g -Wall
LDFLAGS := -nostdlib

BUILD_DIR := build
TARGET    := $(BUILD_DIR)/editor_bmp

SRCS := \
	src/main.s \
	src/io.s \
	src/bmp.s \
	src/filtros.s \
	src/lsb.s \
	src/util.s

OBJS := $(patsubst src/%.s,$(BUILD_DIR)/%.o,$(SRCS))

.PHONY: all run debug clean

all: $(TARGET)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BUILD_DIR)/%.o: src/%.s | $(BUILD_DIR)
	$(AS) $(ASFLAGS) $< -o $@

$(TARGET): $(OBJS)
	$(LD) $(LDFLAGS) $^ -o $@

run: $(TARGET)
	$(QEMU) $(TARGET)

debug: $(TARGET)
	$(QEMU) -g 1234 $(TARGET)

clean:
	rm -rf $(BUILD_DIR)
