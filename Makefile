#checking OS
ifeq ($(OSTYPE),cygwin)
	CLEANUP = rm -f
	MKDIR = mkdir -p
	TARGET_EXTENSION = out
else ifeq ($(OS),Windows_NT)
	CLEANUP = del /F /Q
	MKDIR = mkdir
	TARGET_EXTENSION = exe
else
	CLEANUP = rm -f
	MKDIR = mkdir -p
	TARGET_EXTENSION = out
endif

PG_CFLAGS = $(shell pkg-config --cflags libpq)
PG_LIBS   = $(shell pkg-config --libs libpq)

CC = gcc -c # so we just compile sources into objects, no linking
# -MM outputs source and its dependency list for source so all files in #include "<file>
# -MG missing headers are treated as generated files to not throw file not found error
# -MF specifies output file, to not print to sout
DEPEND = gcc -MM -MG -MF
LINK = gcc 
CCVERSION = c99
CFLAGS = -std=$(CCVERSION) $(CC_INCLUDES) $(PG_CFLAGS) -Wall -Werror -Wextra
LFLAGS = -lncurses $(PG_LIBS)
TESTFLAGS = -DTEST

SRC_DIR = src
BUILD_DIR = bin
INC_DIR = inc
TEST_DIR = test
LIB_DIR = lib
RESULT_DIR = $(BUILD_DIR)/results
OBJECT_DIR = $(BUILD_DIR)/objs
DEPENDS_DIR = $(BUILD_DIR)/deps
UNITY_DIR = $(LIB_DIR)/Unity/src

#patsubst takes every path in 3rd arg that mathes 1st arg pattern, and replaces it with 2nd arg pattern
#filter-out remove all entries in 2nd arg that match 1st arg pattern
APP_OBJS = $(patsubst $(SRC_DIR)/%.c,$(OBJECT_DIR)/%.o,$(SRC))
LIB_SRC  = $(filter-out $(SRC_DIR)/main.c,$(SRC))
LIB_OBJS = $(patsubst $(SRC_DIR)/%.c,$(OBJECT_DIR)/%.o,$(LIB_SRC))

BUILD_PATHS = $(BUILD_DIR) $(DEPENDS_DIR) $(OBJECT_DIR) $(RESULT_DIR)

CC_INCLUDES = -I$(INC_DIR) -I$(LIB_DIR) $(PG_CFLAGS)

# find sources recursively
SRC = $(shell find $(SRC_DIR)/ -type f -name '*.c')
SRCT = $(shell find $(TEST_DIR)/ -type f -name '*.c')

TARGET = $(BUILD_DIR)/truck-nodes.$(TARGET_EXTENSION)


RESULTS = $(patsubst $(TEST_DIR)/%.c,$(RESULT_DIR)/%.txt, $(SRCT))

# before producing .txt result file we need matching executable
# @ - silent command
# $@ - target on the left side of :
# $< - first prerequisite on ther right of :
# $(dir $@) - directory of target
# so create directory for writing target there, execute test binary and write output in prepared directory
$(RESULT_DIR)/%.txt: $(BUILD_DIR)/%.$(TARGET_EXTENSION)
	@$(MKDIR) $(dir $@)
	-./$< > $@ 2>&1

# $^ - automatic variable expanding to all prerequisites separated by ' '
$(BUILD_DIR)/%.$(TARGET_EXTENSION): $(OBJECT_DIR)/%.o $(LIB_OBJS) $(OBJECT_DIR)/unity.o
	@$(MKDIR) $(dir $@)
	$(LINK) -o $@ $^


# when *.o file comes, make check each rule that matches this pattern, and run its recipe
$(OBJECT_DIR)/%.o:: $(TEST_DIR)/%.c
	@$(MKDIR) $(dir $@)
	$(CC) $(CFLAGS) $(TESTFLAGS) $< -o $@

$(OBJECT_DIR)/%.o:: $(SRC_DIR)/%.c
	@$(MKDIR) $(dir $@)
	$(CC) $(CFLAGS) $< -o $@

$(OBJECT_DIR)/%.o:: $(UNITY_DIR)/%.c $(UNITY_DIR)/%.h
	$(CC) $(CFLAGS) $< -o $@

$(DEPENDS_DIR)/%.d:: $(TEST_DIR)/%.c
	$(DEPEND) $@ $<

$(BUILD_DIR):
	$(MKDIR) $(BUILD_DIR)

$(DEPENDS_DIR):
	$(MKDIR) $(DEPENDS_DIR)

$(OBJECT_DIR):
	$(MKDIR) $(OBJECT_DIR)

$(RESULT_DIR):
	$(MKDIR) $(RESULT_DIR)

# phony means target is not associated with files, so dont expect clean file
.PHONY: clean
.PHONY: test
.PHONY: build
.PHONY: run

# | - order only prerequisites, to make sure those directories *JUST* exist before build
build: | $(BUILD_PATHS)
build: $(TARGET)

$(TARGET): $(APP_OBJS)
	$(LINK) $(LFLAGS) -o $@ $^

test: $(BUILD_PATHS) $(RESULTS)
	@echo "-----------------------"
	@echo "PASS:"
	@echo "-----------------------"
	@grep -s "PASS" $(RESULTS) || true
	@echo "-----------------------"
	@echo "IGNORES:"
	@echo "-----------------------"
	@grep -s "IGNORE" $(RESULTS) || true
	@echo "-----------------------"
	@echo "FAILURES:"
	@echo "-----------------------"
	@grep -s FAIL $(RESULTS) || true
	@echo ""
	@echo "DONE"

clean:
	$(CLEANUP) $(BUILD_DIR)/*.$(TARGET_EXTENSION)
	$(CLEANUP) $(OBJECT_DIR)/*.o
	$(CLEANUP) $(RESULT_DIR)/*.txt
	$(CLEANUP) $(DEPENDS_DIR)/*.d

run: $(TARGET)
	./$(TARGET)

# dont remove intermediate files if make is interupted
.PRECIOUS: $(BUILD_DIR)/test%.$(TARGET_EXTENSION)
.PRECIOUS: $(DEPENDS_DIR)/%.d
.PRECIOUS: $(OBJECT_DIR)/%.o
.PRECIOUS: $(RESULT_DIR)/%.txt