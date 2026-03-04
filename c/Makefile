CC := clang
CFLAGS := -std=c11 -O2 -Wall -Wextra $(shell sdl2-config --cflags)
LDFLAGS := $(shell sdl2-config --libs)

TARGET := springmesh
SRC := main.c

all: $(TARGET)

$(TARGET): $(SRC)
	$(CC) $(CFLAGS) -o $@ $^ $(LDFLAGS)

run: $(TARGET)
	./$(TARGET)

clean:
	rm -f $(TARGET)