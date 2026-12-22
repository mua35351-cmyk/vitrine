#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "SGRWallpaper.h"

// The wallpaper is global to redesigned artwork fields. Every layer uses the one prepared bitmap; no view
// decodes the source photo or runs a live blur while scrolling.
SGModSection *SGRWallpaperSection(void) {
    SGModRow *enabled = SGOptionRow(@"Custom wallpaper",
        @"Use your own image behind redesigned Spotify pages.",
        SGRKeyWallpaperEnabled);
    enabled.changed = ^(BOOL on) {
        SGRWallpaperRefresh();
    };

    SGModRow *pick = SGActionRow(@"Choose wallpaper",
        @"Import a photo from your library. The image stays on this device.",
        ^{
            SGRWallpaperPickPhoto(^{
                SGRWallpaperSetEnabled(YES);
            });
        });
    pick.visible = ^BOOL { return SGRWallpaperEnabled(); };

    SGModRow *dim = SGSliderRow(@"Wallpaper darkness",
        @"Keep text and controls readable over bright images.",
        20, 85, 5,
        ^double { return SGRWallpaperDimPercent(); },
        ^(double value) { SGRWallpaperSetDimPercent((NSInteger)lrint(value)); },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%.0f%%", value]; });
    dim.visible = ^BOOL { return SGRWallpaperEnabled() && SGRWallpaperHasImage(); };

    SGModRow *blur = SGSliderRow(@"Wallpaper blur",
        @"Pre-rendered off the main thread; scrolling does not run a live blur.",
        0, 30, 2,
        ^double { return SGRWallpaperBlurAmount(); },
        ^(double value) { SGRWallpaperSetBlurAmount((NSInteger)lrint(value)); },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%.0f pt", value]; });
    blur.visible = ^BOOL { return SGRWallpaperEnabled() && SGRWallpaperHasImage(); };

    SGModRow *remove = SGActionRow(@"Remove wallpaper", nil, ^{
        SGRWallpaperRemove();
    });
    remove.visible = ^BOOL { return SGRWallpaperHasImage(); };
    remove.color = SGRed();

    return SGNotedSection(@"Wallpaper Studio", @[
        SGWithSymbol(enabled, @"photo.on.rectangle.angled"),
        SGWithSymbol(pick, @"photo.badge.plus"),
        SGWithSymbol(dim, @"sun.max"),
        SGWithSymbol(blur, @"drop.halffull"),
        SGWithSymbol(remove, @"trash"),
    ], @"Wallpaper images are stored locally. The player's own Still, Colors, Fluid, Animated, Visualizer, Black and Photo backgrounds remain available.");
}
