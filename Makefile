CROSS_PREFIX ?= i686-w64-mingw32-
CXX = $(CROSS_PREFIX)g++

# Default to debug; use `make release` for an optimized build.
DEBUG ?= 1

ifeq ($(DEBUG),1)
BUILD_DIR := build/debug
CXXFLAGS ?= -O0 -g3 -std=gnu++14
else
BUILD_DIR := build/release
CXXFLAGS ?= -O2 -std=gnu++14
endif

OBJ_DIR := $(BUILD_DIR)/obj
DLL := $(BUILD_DIR)/dinput8.dll
RESOURCE := $(OBJ_DIR)/version.o

LUAJIT_LIB := libs/mingw/libluajit-mingw.a
MINHOOK_LIB := libs/mingw/libMinHook-mingw.a

SOURCES := $(wildcard bbmod/src/*.cpp) $(wildcard bbmod/src/imgui/*.cpp)
OBJECTS := $(patsubst bbmod/src/%.cpp,$(OBJ_DIR)/%.o,$(SOURCES))

ARCH_FLAGS := -m32
CPPFLAGS := -D_M_IX86=600 -D_WINDOWS -DWIN32 -D_WIN32_WINNT=0x0501 \
	-D_CRT_SECURE_NO_WARNINGS -Ibbmod/src
ifeq ($(DEBUG),1)
CPPFLAGS += -DDEBUG -D_DEBUG
endif
LDFLAGS := -m32 -shared -static -Wl,--exclude-all-symbols -Wl,--enable-stdcall-fixup
LDLIBS := -ladvapi32 -lwinmm -ldxguid -luser32 -lgdi32 -limm32 -lshlwapi

.PHONY: all clean release

all: $(DLL)

release:
	$(MAKE) DEBUG=0 all

$(DLL): $(OBJECTS) $(RESOURCE) $(LUAJIT_LIB) $(MINHOOK_LIB) bbmod/dinput8.def
	$(CXX) $(LDFLAGS) -o $@ $(OBJECTS) $(RESOURCE) bbmod/dinput8.def \
		$(LUAJIT_LIB) $(MINHOOK_LIB) $(LDLIBS)

$(OBJ_DIR)/%.o: bbmod/src/%.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(ARCH_FLAGS) $(CPPFLAGS) $(CXXFLAGS) -MMD -MP -c $< -o $@

$(RESOURCE): bbmod/version.rc bbmod/resource.h
	@mkdir -p $(dir $@)
	iconv -f UTF-16 -t UTF-8 $< > $(OBJ_DIR)/version.rc
	$(CROSS_PREFIX)windres -Ibbmod -i $(OBJ_DIR)/version.rc -O coff -o $@

clean:
	rm -rf $(OBJ_DIR) $(DLL)

-include $(OBJECTS:.o=.d)
