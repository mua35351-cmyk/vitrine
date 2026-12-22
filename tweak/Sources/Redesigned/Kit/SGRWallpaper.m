#import <CoreImage/CoreImage.h>
#import "Core/SGCore.h"
#import "SGRWallpaper.h"
#import "SGRPhotoPick.h"

NSNotificationName const SGRWallpaperDidChangeNotification = @"spotifyglass.redesign.wallpaperDidChange";

static UIImage *sg_original;
static UIImage *sg_display;
static BOOL sg_loadStarted, sg_loadFinished;
static NSUInteger sg_generation;
static dispatch_queue_t sg_queue;

static NSURL *wallpaperURL(void) {
    NSURL *support = [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *folder = [support URLByAppendingPathComponent:@"Vitrine" isDirectory:YES];
    return [folder URLByAppendingPathComponent:@"Wallpaper.jpg"];
}

BOOL SGRWallpaperEnabled(void) {
    return SGFlag(SGRKeyWallpaperEnabled, NO);
}

BOOL SGRWallpaperHasImage(void) {
    return sg_original != nil || [NSFileManager.defaultManager fileExistsAtPath:wallpaperURL().path];
}

NSInteger SGRWallpaperDimPercent(void) {
    NSInteger value = SGInt(SGRKeyWallpaperDim, 55);
    return MAX(20, MIN(85, value));
}

NSInteger SGRWallpaperBlurAmount(void) {
    NSInteger value = SGInt(SGRKeyWallpaperBlur, 10);
    return MAX(0, MIN(30, value));
}

static void notifyFields(void) {
    [NSNotificationCenter.defaultCenter postNotificationName:SGRWallpaperDidChangeNotification object:nil];
}

static UIImage *blurred(UIImage *image, NSInteger amount) {
    if (!image || amount <= 0 || !image.CGImage) return image;
    CIImage *input = [CIImage imageWithCGImage:image.CGImage];
    CIFilter *filter = [CIFilter filterWithName:@"CIGaussianBlur"];
    if (!filter) return image;
    [filter setValue:input forKey:kCIInputImageKey];
    [filter setValue:@(amount) forKey:kCIInputRadiusKey];
    CIImage *output = [filter.outputImage imageByCroppingToRect:input.extent];
    static CIContext *context;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        context = [CIContext contextWithOptions:@{kCIContextUseSoftwareRenderer: @NO}];
    });
    CGImageRef result = [context createCGImage:output fromRect:input.extent];
    if (!result) return image;
    UIImage *made = [UIImage imageWithCGImage:result scale:image.scale orientation:image.imageOrientation];
    CGImageRelease(result);
    return made ?: image;
}

static void rebuildDisplayImage(void) {
    NSUInteger generation = ++sg_generation;
    UIImage *source = sg_original;
    NSInteger amount = SGRWallpaperBlurAmount();
    if (!source) {
        sg_display = nil;
        notifyFields();
        return;
    }
    if (!sg_queue) sg_queue = dispatch_queue_create("vitrine.wallpaper.render", DISPATCH_QUEUE_SERIAL);
    dispatch_async(sg_queue, ^{
        UIImage *made = blurred(source, amount);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (generation != sg_generation) return;
            sg_display = made;
            notifyFields();
        });
    });
}

UIImage *SGRWallpaperImage(void) {
    if (!sg_loadStarted) {
        sg_loadStarted = YES;
        NSURL *url = wallpaperURL();
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            UIImage *image = [UIImage imageWithContentsOfFile:url.path];
            image = image ? [image imageByPreparingForDisplay] : nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (sg_loadFinished) return;
                sg_loadFinished = YES;
                if (!sg_original) {
                    sg_original = image;
                    rebuildDisplayImage();
                }
            });
        });
    }
    return sg_display;
}

void SGRWallpaperSetEnabled(BOOL enabled) {
    SGSetEnabled(SGRKeyWallpaperEnabled, enabled);
    SGRWallpaperRefresh();
}

void SGRWallpaperSetDimPercent(NSInteger percent) {
    percent = MAX(20, MIN(85, percent));
    if (SGInt(SGRKeyWallpaperDim, 55) == percent) return;
    SGSetInt(SGRKeyWallpaperDim, percent);
    notifyFields();
}

void SGRWallpaperSetBlurAmount(NSInteger amount) {
    amount = MAX(0, MIN(30, amount));
    if (SGRWallpaperBlurAmount() == amount) return;
    SGSetInt(SGRKeyWallpaperBlur, amount);
    rebuildDisplayImage();
}

void SGRWallpaperRefresh(void) {
    if (SGRWallpaperEnabled()) (void)SGRWallpaperImage();
    notifyFields();
}

void SGRWallpaperPickPhoto(void (^done)(void)) {
    CGSize pixels = UIScreen.mainScreen.nativeBounds.size;
    CGFloat longSide = 2 * MAX(pixels.width, pixels.height);
    SGRPickPhotoToFill(wallpaperURL(), pixels, longSide, ^(UIImage *image) {
        if (!image) return;
        sg_original = image;
        sg_loadStarted = YES;
        sg_loadFinished = YES;
        rebuildDisplayImage();
        if (done) done();
    });
}

void SGRWallpaperRemove(void) {
    sg_generation++;
    [NSFileManager.defaultManager removeItemAtURL:wallpaperURL() error:nil];
    SGRRemovePhoto(wallpaperURL());
    sg_original = nil;
    sg_display = nil;
    sg_loadStarted = YES;
    sg_loadFinished = YES;
    notifyFields();
}
