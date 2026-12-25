// A user-owned wallpaper for redesigned Spotify screens. The image is stored locally in
// Application Support/Vitrine/Wallpaper and shared by artwork fields; it is never uploaded.
#import <UIKit/UIKit.h>

#define SGRKeyWallpaperEnabled @"spotifyglass.redesign.wallpaper.enabled"
#define SGRKeyWallpaperDim @"spotifyglass.redesign.wallpaper.dim"       // percent, 20–85; default 55
#define SGRKeyWallpaperBlur @"spotifyglass.redesign.wallpaper.blur"     // points, 0–30; default 10

extern NSNotificationName const SGRWallpaperDidChangeNotification;

BOOL SGRWallpaperEnabled(void);
BOOL SGRWallpaperHasImage(void);
UIImage *SGRWallpaperImage(void); // cached; nil until the first asynchronous load completes
NSInteger SGRWallpaperDimPercent(void);
NSInteger SGRWallpaperBlurAmount(void);
void SGRWallpaperSetEnabled(BOOL enabled);
void SGRWallpaperSetDimPercent(NSInteger percent);
void SGRWallpaperSetBlurAmount(NSInteger amount);
void SGRWallpaperRefresh(void);
void SGRWallpaperPickPhoto(void (^done)(void));
void SGRWallpaperRemove(void);

@class SGModSection;
SGModSection *SGRWallpaperSection(void);
