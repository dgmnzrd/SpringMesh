CXX := clang++
CXXFLAGS := -std=c++17 -O2 -Wall -Wextra $(shell sdl2-config --cflags)
LDFLAGS := $(shell sdl2-config --libs)

TARGET := springmesh_cpp
SRC := main.cpp

all: $(TARGET)

$(TARGET): $(SRC)
	$(CXX) $(CXXFLAGS) -o $@ $^ $(LDFLAGS)

run: $(TARGET)
	./$(TARGET)

clean:
	rm -f $(TARGET)