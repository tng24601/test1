# Virtual paths are all subfolders!

DIRS	=	$(wildcard */)
vpath %.c $(DIRS)
vpath %.s $(DIRS)
vpath %.h $(DIRS)

BUILD_DIR = obj

# Source files.
#C_SRCS	=	$(wildcard src/ctype/*.c) \
#     			$(wildcard src/*.c)
C_SRCS	=	$(wildcard src/*.c)

S_SRCS	=	$(wildcard *.s) $(wildcard */*.s)

OBJS	=	$(addprefix $(BUILD_DIR)/, \
				$(notdir \
					$(patsubst %.c,%.rel,$(C_SRCS)) \
					$(patsubst %.s,%.rel,$(S_SRCS)) \
				) \
			)

TARGET = testsim

CC = sdcc
AS = sdasz80
AR = sdar
OBJCOPY = sdobjcopy

CFLAGS = --std-c99 -mz80 --no-std-crt0 -o $(TARGET).ihx

ASFLAGS = -l -s -o

# Rules.

.PHONY: all
all: $(OBJS)
	$(CC) $(CFLAGS) --code-loc 0x0100 --data-loc 0x2000 $(OBJS) -o $(TARGET).ihx
	$(OBJCOPY) -I ihex -O binary $(TARGET).ihx $(TARGET).bin

$(BUILD_DIR)/%.rel: src/%.s
	$(AS) $(ASFLAGS) $@ $<

$(BUILD_DIR)/%.rel: src/%.c
	$(CC) $(CFLAGS) $< -c -o $@

$(BUILD_DIR)/%.rel: app/%.c
	$(CC) $(CFLAGS) $< -c -o $@

$(BUILD_DIR)/%.rel: %.h

# # sdcc --std-c11 -mz80 --no-std-crt0 --nostdinc --nostdlib --code-loc 0x2000 --data-loc 0x3000 --debug main.c

clean:
	rm -rf $(BUILD_DIR) $(TARGET).bin $(TARGET).ihx $(TARGET).sym $(TARGET).map $(TARGET).noi $(TARGET).lk
	@mkdir -p obj
