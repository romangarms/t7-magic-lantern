//#include "all_features.h"

#define FEATURE_FLEXINFO

#define FEATURE_DONT_CLICK_ME
#define FEATURE_SHOW_SHUTTER_COUNT
#define FEATURE_SHOW_FREE_MEMORY
#define FEATURE_SCREENSHOT

#define CONFIG_LIVEVIEW

// Mostly working - task display is too crowded.
#define CONFIG_TSKMON
#define FEATURE_SHOW_TASKS
#define FEATURE_SHOW_CPU_USAGE
#define FEATURE_SHOW_GUI_EVENTS

#define FEATURE_INTERVALOMETER

// enable global draw
#define FEATURE_GLOBAL_DRAW
#define FEATURE_CROPMARKS

// Needs testing, hopefully works
#define CONFIG_CRASH_LOG

#undef CONFIG_ADDITIONAL_VERSION
#undef CONFIG_AUTOBACKUP_ROM

#undef CONFIG_PROP_REQUEST_CHANGE

// Raw histogram in image review (photo raw buffer via EDMAC channel 2, read-only).
// Groundwork for Auto ETTR. LiveView raw is off (see internals.h).
#define FEATURE_HISTOGRAM
#define FEATURE_RAW_HISTOGRAM
// Draw ML overlays (histogram) in image review: Overlay > Global Draw > "ON, all modes"
#define FEATURE_OVERLAYS_IN_PLAYBACK_MODE
