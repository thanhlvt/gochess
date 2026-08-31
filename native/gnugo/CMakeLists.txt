cmake_minimum_required(VERSION 3.10)
project(gnugo_ffi C)

# Builds libgnugo.so: the GNU Go 3.8 engine (vendored under ../gnugo-3.8,
# GPL - see ../gnugo-3.8/COPYING) plus gnugo_api.c, our thin dart:ffi
# wrapper around it. Pattern databases are pre-generated (see
# ../gnugo/generated/README.md for how) and checked in as plain C source
# under ./generated/, so this build never needs to run GNU Go's own
# host-only pattern-compiler tools (mkpat/mkeyes/mkmcpat/joseki).

set(GNUGO_SRC ${CMAKE_CURRENT_SOURCE_DIR}/../gnugo-3.8)

add_definitions(-DHAVE_CONFIG_H)

# GNU Go's own autotools/CMake config header assumes a POSIX-ish target;
# Android/Bionic satisfies every check it makes (unistd.h, gettimeofday,
# vsnprintf, sys/time.h), so this is the same set of defaults as the
# upstream config.h.cmake (see ../gnugo-3.8/config.h.cmake) with all the
# CHECK_INCLUDE_FILES/CHECK_FUNCTION_EXISTS results hardcoded to "yes"
# rather than actually probed, plus GNU Go's own feature-flag defaults
# (ruleset, search depth/level, experimental modules) copied verbatim.
file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/config.h
"#define CHINESE_RULES 0\n\
#define RESIGNATION_ALLOWED 1\n\
#define DEFAULT_LEVEL 10\n\
#define COSMIC_GNUGO 0\n\
#define OWL_NODE_LIMIT 1000\n\
#define SEMEAI_NODE_LIMIT 500\n\
#define DEFAULT_MEMORY -1\n\
#define EXPERIMENTAL_OWL_EXT 0\n\
#define LARGE_SCALE 0\n\
#define ORACLE 0\n\
#define OWL_THREATS 0\n\
#define USE_BREAK_IN 1\n\
#define EXPERIMENTAL_CONNECTIONS 1\n\
#define ALTERNATE_CONNECTIONS 1\n\
#define GRID_OPT 1\n\
#define VERSION \"3.8\"\n\
#define HAVE_UNISTD_H 1\n\
#define HAVE_SYS_TIME_H 1\n\
#define HAVE_SYS_TIMES_H 1\n\
#define HAVE_SYS_TYPES_H 1\n\
#define HAVE_GETTIMEOFDAY 1\n\
#define HAVE_TIMES 1\n\
#define HAVE_USLEEP 1\n\
#define HAVE_VSNPRINTF 1\n\
#define TIME_WITH_SYS_TIME 1\n\
#define SIZEOF_LONG 8\n")

include_directories(
    ${CMAKE_CURRENT_BINARY_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${GNUGO_SRC}/engine
    ${GNUGO_SRC}/sgf
    ${GNUGO_SRC}/utils
    ${GNUGO_SRC}/patterns
)

# 1:1 with engine_STAT_SRCS in gnugo-3.8/engine/CMakeLists.txt, minus
# nothing - all of it is needed by genmove().
set(ENGINE_SRCS
    ${GNUGO_SRC}/engine/aftermath.c
    ${GNUGO_SRC}/engine/board.c
    ${GNUGO_SRC}/engine/boardlib.c
    ${GNUGO_SRC}/engine/breakin.c
    ${GNUGO_SRC}/engine/cache.c
    ${GNUGO_SRC}/engine/clock.c
    ${GNUGO_SRC}/engine/combination.c
    ${GNUGO_SRC}/engine/dragon.c
    ${GNUGO_SRC}/engine/endgame.c
    ${GNUGO_SRC}/engine/filllib.c
    ${GNUGO_SRC}/engine/fuseki.c
    ${GNUGO_SRC}/engine/genmove.c
    ${GNUGO_SRC}/engine/globals.c
    ${GNUGO_SRC}/engine/handicap.c
    ${GNUGO_SRC}/engine/hash.c
    ${GNUGO_SRC}/engine/influence.c
    ${GNUGO_SRC}/engine/interface.c
    ${GNUGO_SRC}/engine/matchpat.c
    ${GNUGO_SRC}/engine/montecarlo.c
    ${GNUGO_SRC}/engine/move_reasons.c
    ${GNUGO_SRC}/engine/movelist.c
    ${GNUGO_SRC}/engine/optics.c
    ${GNUGO_SRC}/engine/oracle.c
    ${GNUGO_SRC}/engine/owl.c
    ${GNUGO_SRC}/engine/persistent.c
    ${GNUGO_SRC}/engine/printutils.c
    ${GNUGO_SRC}/engine/readconnect.c
    ${GNUGO_SRC}/engine/reading.c
    ${GNUGO_SRC}/engine/semeai.c
    ${GNUGO_SRC}/engine/sgfdecide.c
    ${GNUGO_SRC}/engine/sgffile.c
    ${GNUGO_SRC}/engine/shapes.c
    ${GNUGO_SRC}/engine/showbord.c
    ${GNUGO_SRC}/engine/surround.c
    ${GNUGO_SRC}/engine/unconditional.c
    ${GNUGO_SRC}/engine/utils.c
    ${GNUGO_SRC}/engine/value_moves.c
    ${GNUGO_SRC}/engine/worm.c
)

set(SGF_SRCS
    ${GNUGO_SRC}/sgf/sgf_utils.c
    ${GNUGO_SRC}/sgf/sgfnode.c
    ${GNUGO_SRC}/sgf/sgftree.c
)

# getopt/getopt1/winsocket are CLI-argument-parsing and Windows-socket code
# used only by the `gnugo` command-line executable, not by the engine
# itself - deliberately excluded.
set(UTILS_SRCS
    ${GNUGO_SRC}/utils/random.c
    ${GNUGO_SRC}/utils/gg_utils.c
)

set(PATTERNS_SRCS
    ${GNUGO_SRC}/patterns/connections.c
    ${GNUGO_SRC}/patterns/helpers.c
    ${GNUGO_SRC}/patterns/transform.c
)

file(GLOB GENERATED_PATTERN_SRCS ${CMAKE_CURRENT_SOURCE_DIR}/generated/*.c)

add_library(gnugo SHARED
    gnugo_api.c
    ${ENGINE_SRCS}
    ${SGF_SRCS}
    ${UTILS_SRCS}
    ${PATTERNS_SRCS}
    ${GENERATED_PATTERN_SRCS}
)

target_link_libraries(gnugo m)

# Old, GNU-style C with implicit tentative definitions across translation
# units (e.g. `int meaningless_white_moves;` repeated in mkpat.c/dfa.c at
# the host-tool build stage) - modern compilers default -fno-common, which
# breaks this. Not actually hit by the sources linked here, but harmless
# and keeps this build resilient if that ever changes.
target_compile_options(gnugo PRIVATE -fcommon -w)
