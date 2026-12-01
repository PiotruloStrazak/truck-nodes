CC = gcc
CCVERSION = c99
CFLAGS = -std=$(CCVERSION) -I$(INC_DIR) -Wall -Werror -Wextra

SRC_DIR = src
BUILD_DIR = bin
INC_DIR = include

SRC = $(shell find src/ -type f -name '*.c')

TARGET = $(BUILD_DIR)/truck-nodes

.PHONY: all build clean
all: clean build run

clean:
	rm -rf $(BUILD_DIR)

build:
	mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) $(SRC) -o $(TARGET)

run:
	$(TARGET)