// The redesign's Liquid Glass settings (Appearance page), read once at launch by SGRGlassLook.x and handed to
// Core/SGGlass.h's SGGlassSetLook. Only where the system draws the glass: iOS 26 and later.
#import "Settings/SGModPage.h"

#define SGRKeyGlassStyle @"spotifyglass.redesign.glassStyle"   // 0 Regular, 1 Clear
#define SGRKeyGlassTint @"spotifyglass.redesign.glassTint"     // off: untinted
#define SGRKeyGlassTouch @"spotifyglass.redesign.glassTouch"   // off: the glass does not react to touch
#define SGRKeyGlassTintColor @"spotifyglass.redesign.glassTintColor" // -1 follows the accent; otherwise 0xRRGGBB
#define SGRKeyGlassTintStrength @"spotifyglass.redesign.glassTintStrength" // 5–40 percent; default 20

SGModSection *SGRGlassSection(void);   // nil below iOS 26
NSInteger SGRGlassStyle(void);          // the stored style, 0 or 1
NSInteger SGRGlassTintRGB(void);         // custom tint or the current accent
NSInteger SGRGlassTintStrength(void);   // clamped to 5–40 percent
