#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Redesigned/Kit/SGRField.h"
#import "Redesigned/Lyrics/SGRKaraokeView.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SGLastTrack.h"
#import "Shared/Navigation/Links.h"
#import "LyricsStudio.h"

#pragma mark - the disc

@interface SGRStudioDiscView : UIView
- (void)setSpinning:(BOOL)spinning;
@end

@implementation SGRStudioDiscView {
    CAGradientLayer *_finish;
    NSMutableArray<CAShapeLayer *> *_rings;
    UIView *_hub;
    BOOL _spinning;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = [UIColor colorWithWhite:0.035 alpha:1];
    self.layer.cornerRadius = 999;
    self.layer.borderWidth = 1;
    self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.14].CGColor;
    self.layer.shadowColor = UIColor.blackColor.CGColor;
    self.layer.shadowOpacity = 0.42;
    self.layer.shadowRadius = 22;
    self.layer.shadowOffset = CGSizeMake(0, 12);
    self.clipsToBounds = NO;

    _finish = [CAGradientLayer layer];
    _finish.type = kCAGradientLayerConic;
    _finish.colors = @[
        (id)[UIColor colorWithWhite:1 alpha:0.14].CGColor,
        (id)[UIColor colorWithWhite:1 alpha:0.015].CGColor,
        (id)[UIColor colorWithRed:0.20 green:0.50 blue:0.62 alpha:0.15].CGColor,
        (id)[UIColor colorWithWhite:1 alpha:0.025].CGColor,
        (id)[UIColor colorWithRed:0.52 green:0.30 blue:0.68 alpha:0.12].CGColor,
        (id)[UIColor colorWithWhite:1 alpha:0.04].CGColor,
    ];
    _finish.locations = @[@0, @0.18, @0.34, @0.55, @0.76, @1];
    _finish.startPoint = CGPointMake(0.5, 0.5);
    _finish.endPoint = CGPointMake(1, 0.5);
    _finish.cornerRadius = 999;
    _finish.masksToBounds = YES;
    [self.layer addSublayer:_finish];

    _rings = [NSMutableArray array];
    for (NSUInteger i = 0; i < 7; i++) {
        CAShapeLayer *ring = [CAShapeLayer layer];
        ring.fillColor = UIColor.clearColor.CGColor;
        ring.strokeColor = [UIColor colorWithWhite:1 alpha:(i % 2 ? 0.035 : 0.065)].CGColor;
        ring.lineWidth = i == 0 ? 1.0 : 0.65;
        [_finish addSublayer:ring];
        [_rings addObject:ring];
    }

    _hub = [UIView new];
    _hub.backgroundColor = [UIColor colorWithWhite:0.075 alpha:1];
    _hub.layer.cornerRadius = 11;
    _hub.layer.borderWidth = 1;
    _hub.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.16].CGColor;
    _hub.userInteractionEnabled = NO;
    [self addSubview:_hub];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _finish.frame = self.bounds;
    CGPoint center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
    CGFloat radius = MIN(self.bounds.size.width, self.bounds.size.height) * 0.47;
    for (NSUInteger i = 0; i < _rings.count; i++) {
        CGFloat r = radius * (0.22 + 0.105 * i);
        UIBezierPath *path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(center.x - r, center.y - r, 2 * r, 2 * r)];
        _rings[i].path = path.CGPath;
        _rings[i].frame = self.bounds;
    }
    _hub.bounds = CGRectMake(0, 0, 22, 22);
    _hub.center = center;
    self.layer.shadowPath = [UIBezierPath bezierPathWithOvalInRect:self.bounds].CGPath;
}

- (void)setSpinning:(BOOL)spinning {
    if (_spinning == spinning) return;
    _spinning = spinning;
    [_finish removeAnimationForKey:@"vitrine.disc.rotation"];
    if (!spinning || SGRReduceMotion()) return;
    CABasicAnimation *rotation = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    rotation.fromValue = @0;
    rotation.toValue = @(M_PI * 2);
    rotation.duration = 24;
    rotation.repeatCount = HUGE_VALF;
    rotation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [_finish addAnimation:rotation forKey:@"vitrine.disc.rotation"];
}

@end

#pragma mark - page

@interface SGRLyricsStudioController : SGPage <SGPlayerStateObserver, UITextFieldDelegate>
@end

@implementation SGRLyricsStudioController {
    UIView *_stage;
    SGRArtworkField *_wallpaperField;
    UIVisualEffectView *_searchGlass;
    UITextField *_searchField;
    UIButton *_searchButton;

    UIView *_artworkPanel;
    SGRStudioDiscView *_disc;
    UIView *_coverPlate;
    UIImageView *_albumCover;
    UILabel *_titleLabel;
    UILabel *_artistLabel;
    UILabel *_artworkEyebrow;

    UIView *_lyricsPanel;
    UILabel *_lyricsHeading;
    UILabel *_lyricsHint;
    UIButton *_duetButton;
    UIView *_combinedHost;
    UIView *_duetContainer;
    UIView *_leftLane;
    UIView *_rightLane;
    UIView *_leftLyricsHost;
    UIView *_rightLyricsHost;
    UIButton *_leftVoiceTitle;
    UIButton *_rightVoiceTitle;
    SGRKaraokeView *_combinedLyrics;
    SGRKaraokeView *_leftLyrics;
    SGRKaraokeView *_rightLyrics;

    NSString *_trackURI;
    NSString *_searchOriginURI;
    NSString *_lyricsTrackID;
    NSArray<NSString *> *_voices;
    NSString *_leftVoiceID;
    NSString *_rightVoiceID;
    BOOL _awaitingSongSelection;
    BOOL _duetEnabled;
    BOOL _duetUserChoice;
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStylePlain])) return nil;
    self.title = @"Lyrics Studio";
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.backgroundColor = UIColor.blackColor;
    self.tableView.backgroundColor = UIColor.blackColor;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.scrollEnabled = NO;
    self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;

    [self buildInterface];
    SGAddPlayerStateObserver(self);
    // posted on main: SGKaraokeLinesKeptNotification is emitted by the lyrics engine on its main queue.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(lyricsWereKept:)
                                               name:SGKaraokeLinesKeptNotification object:nil];
    [self refreshTrack];
    [self refreshVoiceOptions];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)buildInterface {
    _stage = [UIView new];
    _stage.translatesAutoresizingMaskIntoConstraints = NO;
    _stage.backgroundColor = UIColor.clearColor;
    [self.tableView addSubview:_stage];
    _wallpaperField = [[SGRArtworkField alloc] initWithFrame:CGRectZero];
    [_stage addSubview:_wallpaperField];
    [_stage sendSubviewToBack:_wallpaperField];
    [NSLayoutConstraint activateConstraints:@[
        [_stage.leadingAnchor constraintEqualToAnchor:self.tableView.leadingAnchor],
        [_stage.trailingAnchor constraintEqualToAnchor:self.tableView.trailingAnchor],
        [_stage.topAnchor constraintEqualToAnchor:self.tableView.safeAreaLayoutGuide.topAnchor],
        [_stage.bottomAnchor constraintEqualToAnchor:self.tableView.safeAreaLayoutGuide.bottomAnchor],
    ]];

    _searchGlass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    _searchGlass.clipsToBounds = YES;
    _searchGlass.layer.cornerRadius = 18;
    _searchGlass.layer.cornerCurve = kCACornerCurveContinuous;
    _searchGlass.layer.borderWidth = 1;
    _searchGlass.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.12].CGColor;
    [_stage addSubview:_searchGlass];

    _searchField = [UITextField new];
    _searchField.delegate = self;
    _searchField.textColor = UIColor.whiteColor;
    _searchField.tintColor = UIColor.whiteColor;
    _searchField.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    _searchField.placeholder = @"Search songs, artists or albums";
    _searchField.returnKeyType = UIReturnKeySearch;
    _searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    _searchField.autocorrectionType = UITextAutocorrectionTypeNo;
    _searchField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _searchField.leftViewMode = UITextFieldViewModeAlways;
    UIImageView *searchGlyph = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"magnifyingglass"]];
    searchGlyph.tintColor = [UIColor colorWithWhite:1 alpha:0.55];
    searchGlyph.contentMode = UIViewContentModeCenter;
    searchGlyph.frame = CGRectMake(0, 0, 36, 40);
    _searchField.leftView = searchGlyph;
    [_searchGlass.contentView addSubview:_searchField];

    _searchButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_searchButton setTitle:@"Search" forState:UIControlStateNormal];
    [_searchButton setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    _searchButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _searchButton.backgroundColor = UIColor.whiteColor;
    _searchButton.layer.cornerRadius = 13;
    _searchButton.layer.cornerCurve = kCACornerCurveContinuous;
    [_searchButton addTarget:self action:@selector(searchTapped) forControlEvents:UIControlEventTouchUpInside];
    [_searchGlass.contentView addSubview:_searchButton];

    _artworkPanel = [UIView new];
    _artworkPanel.backgroundColor = [UIColor colorWithWhite:1 alpha:0.018];
    _artworkPanel.layer.cornerRadius = 24;
    _artworkPanel.layer.cornerCurve = kCACornerCurveContinuous;
    [_stage addSubview:_artworkPanel];

    _disc = [[SGRStudioDiscView alloc] initWithFrame:CGRectZero];
    [_artworkPanel addSubview:_disc];

    _coverPlate = [UIView new];
    _coverPlate.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1];
    _coverPlate.layer.cornerRadius = 16;
    _coverPlate.layer.cornerCurve = kCACornerCurveContinuous;
    _coverPlate.layer.borderWidth = 1;
    _coverPlate.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;
    _coverPlate.layer.shadowColor = UIColor.blackColor.CGColor;
    _coverPlate.layer.shadowOpacity = 0.55;
    _coverPlate.layer.shadowRadius = 18;
    _coverPlate.layer.shadowOffset = CGSizeMake(0, 10);
    _albumCover = [UIImageView new];
    _albumCover.contentMode = UIViewContentModeScaleAspectFill;
    _albumCover.clipsToBounds = YES;
    _albumCover.layer.cornerRadius = 15;
    _albumCover.layer.cornerCurve = kCACornerCurveContinuous;
    _albumCover.image = [UIImage systemImageNamed:@"music.note"];
    _albumCover.tintColor = [UIColor colorWithWhite:1 alpha:0.42];
    _albumCover.backgroundColor = [UIColor colorWithWhite:1 alpha:0.04];
    [_coverPlate addSubview:_albumCover];
    [_artworkPanel addSubview:_coverPlate];

    _artworkEyebrow = [UILabel new];
    _artworkEyebrow.text = @"NOW PLAYING";
    _artworkEyebrow.textColor = [UIColor colorWithWhite:1 alpha:0.48];
    _artworkEyebrow.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    _artworkEyebrow.textAlignment = NSTextAlignmentCenter;
    [_artworkPanel addSubview:_artworkEyebrow];

    _titleLabel = [UILabel new];
    _titleLabel.text = @"Choose a song";
    _titleLabel.textColor = UIColor.whiteColor;
    _titleLabel.font = [UIFont systemFontOfSize:21 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 2;
    _titleLabel.adjustsFontForContentSizeCategory = YES;
    [_artworkPanel addSubview:_titleLabel];

    _artistLabel = [UILabel new];
    _artistLabel.text = @"Search Spotify to begin";
    _artistLabel.textColor = [UIColor colorWithWhite:1 alpha:0.58];
    _artistLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    _artistLabel.numberOfLines = 2;
    _artistLabel.adjustsFontForContentSizeCategory = YES;
    [_artworkPanel addSubview:_artistLabel];

    _lyricsPanel = [UIView new];
    _lyricsPanel.backgroundColor = [UIColor colorWithWhite:1 alpha:0.025];
    _lyricsPanel.layer.cornerRadius = 24;
    _lyricsPanel.layer.cornerCurve = kCACornerCurveContinuous;
    _lyricsPanel.layer.borderWidth = 1;
    _lyricsPanel.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.08].CGColor;
    [_stage addSubview:_lyricsPanel];

    _lyricsHeading = [UILabel new];
    _lyricsHeading.text = @"LYRICS";
    _lyricsHeading.textColor = [UIColor colorWithWhite:1 alpha:0.48];
    _lyricsHeading.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
    _lyricsHeading.text = @"LYRICS";
    [_lyricsPanel addSubview:_lyricsHeading];

    _duetButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_duetButton setTitle:@"Split duet" forState:UIControlStateNormal];
    [_duetButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [_duetButton setTitleColor:[UIColor colorWithWhite:1 alpha:0.30] forState:UIControlStateDisabled];
    _duetButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _duetButton.backgroundColor = [UIColor colorWithWhite:1 alpha:0.07];
    _duetButton.layer.cornerRadius = 12;
    _duetButton.layer.cornerCurve = kCACornerCurveContinuous;
    _duetButton.layer.borderWidth = 1;
    _duetButton.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.10].CGColor;
    _duetButton.enabled = NO;
    [_duetButton addTarget:self action:@selector(toggleDuet) forControlEvents:UIControlEventTouchUpInside];
    [_lyricsPanel addSubview:_duetButton];

    _combinedHost = [UIView new];
    _combinedLyrics = [[SGRKaraokeView alloc] initWithFrame:CGRectZero];
    _combinedLyrics.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_combinedHost addSubview:_combinedLyrics];
    [_lyricsPanel addSubview:_combinedHost];

    _duetContainer = [UIView new];
    _duetContainer.hidden = YES;
    _leftLane = [UIView new];
    _rightLane = [UIView new];
    _leftVoiceTitle = [UIButton buttonWithType:UIButtonTypeSystem];
    _rightVoiceTitle = [UIButton buttonWithType:UIButtonTypeSystem];
    for (UIButton *button in @[_leftVoiceTitle, _rightVoiceTitle]) {
        [button setTitleColor:[UIColor colorWithWhite:1 alpha:0.62] forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
        button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        button.showsMenuAsPrimaryAction = YES;
        button.accessibilityHint = @"Choose which singer appears in this column.";
    }
    [_leftVoiceTitle setTitle:@"SINGER 1" forState:UIControlStateNormal];
    [_rightVoiceTitle setTitle:@"SINGER 2" forState:UIControlStateNormal];
    [_leftLane addSubview:_leftVoiceTitle];
    [_rightLane addSubview:_rightVoiceTitle];
    _leftLyricsHost = [UIView new];
    _rightLyricsHost = [UIView new];
    _leftLyrics = [[SGRKaraokeView alloc] initWithFrame:CGRectZero];
    _rightLyrics = [[SGRKaraokeView alloc] initWithFrame:CGRectZero];
    _leftLyrics.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _rightLyrics.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_leftLyricsHost addSubview:_leftLyrics];
    [_rightLyricsHost addSubview:_rightLyrics];
    [_leftLane addSubview:_leftLyricsHost];
    [_rightLane addSubview:_rightLyricsHost];
    [_duetContainer addSubview:_leftLane];
    [_duetContainer addSubview:_rightLane];
    [_lyricsPanel addSubview:_duetContainer];

    _lyricsHint = [UILabel new];
    _lyricsHint.text = @"Play a song or search Spotify. Synchronized lyrics appear here when available.";
    _lyricsHint.textColor = [UIColor colorWithWhite:1 alpha:0.42];
    _lyricsHint.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    _lyricsHint.textAlignment = NSTextAlignmentCenter;
    _lyricsHint.numberOfLines = 3;
    _lyricsHint.userInteractionEnabled = NO;
    [_lyricsPanel addSubview:_lyricsHint];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutStage];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshTrack];
    [self refreshVoiceOptions];
}

- (void)layoutStage {
    if (!_stage) return;
    CGRect bounds = _stage.bounds;
    _wallpaperField.frame = bounds;
    CGFloat width = bounds.size.width, height = bounds.size.height;
    if (width < 1 || height < 1) return;
    CGFloat sideMargin = width >= 760 ? 20 : 14;
    CGFloat searchHeight = 48;
    _searchGlass.frame = CGRectMake(sideMargin, 10, width - 2 * sideMargin, searchHeight);
    _searchField.frame = CGRectMake(0, 0, _searchGlass.bounds.size.width - 92, searchHeight);
    _searchButton.frame = CGRectMake(_searchGlass.bounds.size.width - 78, 6, 68, searchHeight - 12);
    CGFloat contentY = 10 + searchHeight + 14;
    CGFloat bottom = height - 12;
    BOOL tablet = width >= 760;

    if (tablet) {
        CGFloat leftWidth = MIN(340, MAX(280, width * 0.36));
        CGFloat gap = 16;
        _artworkPanel.frame = CGRectMake(sideMargin, contentY, leftWidth, bottom - contentY);
        _lyricsPanel.frame = CGRectMake(sideMargin + leftWidth + gap, contentY,
                                        width - 2 * sideMargin - leftWidth - gap, bottom - contentY);

        CGFloat panelWidth = _artworkPanel.bounds.size.width;
        CGFloat panelHeight = _artworkPanel.bounds.size.height;
        CGFloat discSide = MIN(250, MIN(panelWidth * 0.84, MAX(160, (panelHeight - 180) * 0.58)));
        CGFloat artSide = discSide * 0.72;
        CGFloat discX = (panelWidth - discSide) / 2 + discSide * 0.10;
        CGFloat discY = MAX(22, (panelHeight - discSide - 150) * 0.40);
        _disc.frame = CGRectMake(discX, discY, discSide, discSide);
        CGFloat artX = discX - discSide * 0.25;
        CGFloat artY = discY + (discSide - artSide) / 2;
        _coverPlate.frame = CGRectMake(artX, artY, artSide, artSide);
        _albumCover.frame = _coverPlate.bounds;
        _coverPlate.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:_coverPlate.bounds cornerRadius:16].CGPath;

        _artworkEyebrow.frame = CGRectMake(18, discY + discSide + 28, panelWidth - 36, 16);
        _titleLabel.frame = CGRectMake(18, CGRectGetMaxY(_artworkEyebrow.frame) + 12, panelWidth - 36, 58);
        _artistLabel.frame = CGRectMake(18, CGRectGetMaxY(_titleLabel.frame) + 4, panelWidth - 36, 48);
    } else {
        CGFloat artHeight = 132;
        _artworkPanel.frame = CGRectMake(sideMargin, contentY, width - 2 * sideMargin, artHeight);
        _lyricsPanel.frame = CGRectMake(sideMargin, contentY + artHeight + 12,
                                        width - 2 * sideMargin, MAX(160, bottom - contentY - artHeight - 12));
        CGFloat discSide = 112, artSide = 84;
        CGFloat discX = 40, discY = 10;
        _disc.frame = CGRectMake(discX, discY, discSide, discSide);
        _coverPlate.frame = CGRectMake(10, discY + (discSide - artSide) / 2, artSide, artSide);
        _albumCover.frame = _coverPlate.bounds;
        _coverPlate.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:_coverPlate.bounds cornerRadius:16].CGPath;

        CGFloat textX = 168;
        _artworkEyebrow.frame = CGRectMake(textX, 20, MAX(60, width - textX - 16), 14);
        _titleLabel.frame = CGRectMake(textX, 42, MAX(60, width - textX - 16), 48);
        _artistLabel.frame = CGRectMake(textX, 92, MAX(60, width - textX - 16), 36);
    }

    CGRect lyricBounds = _lyricsPanel.bounds;
    _lyricsHeading.frame = CGRectMake(18, 16, lyricBounds.size.width - 120, 18);
    _duetButton.frame = CGRectMake(lyricBounds.size.width - 108, 10, 92, 30);
    CGFloat lyricTop = 48;
    CGRect body = CGRectMake(10, lyricTop, lyricBounds.size.width - 20, MAX(80, lyricBounds.size.height - lyricTop - 10));
    _combinedHost.frame = body;
    _combinedLyrics.frame = _combinedHost.bounds;
    _duetContainer.frame = body;
    BOOL sideBySide = tablet;
    CGFloat laneGap = 12;
    if (sideBySide) {
        CGFloat laneWidth = (body.size.width - laneGap) / 2;
        _leftLane.frame = CGRectMake(body.origin.x, body.origin.y, laneWidth, body.size.height);
        _rightLane.frame = CGRectMake(body.origin.x + laneWidth + laneGap, body.origin.y, laneWidth, body.size.height);
    } else {
        CGFloat laneHeight = (body.size.height - laneGap) / 2;
        _leftLane.frame = CGRectMake(body.origin.x, body.origin.y, body.size.width, laneHeight);
        _rightLane.frame = CGRectMake(body.origin.x, body.origin.y + laneHeight + laneGap, body.size.width, laneHeight);
    }
    for (UIView *lane in @[_leftLane, _rightLane]) {
        UILabel *voiceTitle = lane == _leftLane ? _leftVoiceTitle : _rightVoiceTitle;
        UIView *host = lane == _leftLane ? _leftLyricsHost : _rightLyricsHost;
        voiceTitle.frame = CGRectMake(8, 4, lane.bounds.size.width - 16, 16);
        host.frame = CGRectMake(0, 24, lane.bounds.size.width, MAX(40, lane.bounds.size.height - 24));
    }
    _leftLyrics.frame = _leftLyricsHost.bounds;
    _rightLyrics.frame = _rightLyricsHost.bounds;
    _lyricsHint.frame = CGRectInset(body, 24, 24);
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self refreshTrack];
    [self refreshVoiceOptions];
    NSString *reported = SGURIString(state.track.URI);
    if (_awaitingSongSelection && !state.isPaused && reported.length && ![reported isEqualToString:_searchOriginURI]) {
        _awaitingSongSelection = NO;
        UINavigationController *navigation = self.navigationController;
        if ([navigation.viewControllers containsObject:self]) {
            [navigation popToViewController:self animated:YES];
        }
    }
}

- (void)lyricsWereKept:(NSNotification *)note {
    NSString *track = SGKaraokePlayingTrack();
    if (!track.length || (note.object && ![note.object isEqual:track])) return;
    [self refreshVoiceOptions];
}

- (void)refreshTrack {
    SGShownTrack *shown = SGShownTrackNow();
    NSString *stateURI = SGURIString(SGPlayerState().track.URI);
    NSString *uri = shown.uri.length ? shown.uri : stateURI;
    BOOL changed = uri.length && ![uri isEqualToString:_trackURI];
    if (changed) {
        _trackURI = [uri copy];
        _albumCover.image = [UIImage systemImageNamed:@"music.note"];
        _duetUserChoice = NO;
        _duetEnabled = NO;
    }
    _titleLabel.text = shown.title.length ? shown.title : @"Choose a song";
    _artistLabel.text = shown.artist.length ? shown.artist : @"Search Spotify to begin";
    SPTPlayerState *state = SGPlayerState();
    [_disc setSpinning:(!state.isPaused && state.track != nil)];
    if (changed && shown) {
        NSString *requestedURI = [uri copy];
        __weak SGRLyricsStudioController *weakSelf = self;
        SGShownTrackArtwork(shown, ^(UIImage *image) {
            SGRLyricsStudioController *page = weakSelf;
            if (!page || !image || ![page->_trackURI isEqualToString:requestedURI]) return;
            page->_albumCover.image = image;
            if (!page.view.window || SGRReduceMotion()) return;
            page->_coverPlate.alpha = 0;
            page->_coverPlate.transform = CGAffineTransformMakeScale(0.965, 0.965);
            [UIView animateWithDuration:0.26 delay:0 usingSpringWithDamping:0.92 initialSpringVelocity:0
                                options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                             animations:^{
                page->_coverPlate.alpha = 1;
                page->_coverPlate.transform = CGAffineTransformIdentity;
            } completion:nil];
        });
    }
    if (changed) {
        NSString *trackID = SGKaraokePlayingTrack();
        _lyricsTrackID = [trackID copy];
        [self refreshVoiceOptions];
    }
}

- (void)refreshVoiceOptions {
    NSString *trackID = SGKaraokePlayingTrack();
    if (!trackID.length) {
        _voices = @[];
    } else {
        NSArray<SGKaraokeLine *> *lines = SGKaraokeLinesForTrack(trackID);
        NSMutableArray<NSString *> *voices = [NSMutableArray array];
        for (SGKaraokeLine *line in lines) {
            if (line.voice.length && ![voices containsObject:line.voice]) [voices addObject:line.voice];
        }
        _voices = [voices copy];
    }
    BOOL canSplit = _voices.count > 1;
    _duetButton.enabled = canSplit;
    if (!canSplit) {
        _duetEnabled = NO;
        _leftVoiceID = _voices.firstObject;
        _rightVoiceID = nil;
    } else {
        if (![_voices containsObject:_leftVoiceID]) _leftVoiceID = _voices[0];
        if (![_voices containsObject:_rightVoiceID] || [_rightVoiceID isEqualToString:_leftVoiceID]) {
            _rightVoiceID = nil;
            for (NSString *candidate in _voices) {
                if (![candidate isEqualToString:_leftVoiceID]) { _rightVoiceID = candidate; break; }
            }
        }
        if (!_duetUserChoice && self.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular) _duetEnabled = YES;
    }

    _leftLyrics.voiceFilter = _leftVoiceID;
    _rightLyrics.voiceFilter = _rightVoiceID;
    [self refreshVoicePickerMenus];
    [self updateLyricMode];
}

- (void)refreshVoicePickerMenus {
    NSString *(^label)(NSUInteger, NSString *) = ^NSString *(NSUInteger index, NSString *voice) {
        if (!voice.length) return index == 0 ? @"SINGER 1" : @"SINGER 2";
        return [NSString stringWithFormat:@"SINGER %lu · %@", (unsigned long)(index + 1), voice.uppercaseString];
    };
    [_leftVoiceTitle setTitle:label(0, _leftVoiceID) forState:UIControlStateNormal];
    [_rightVoiceTitle setTitle:label(1, _rightVoiceID) forState:UIControlStateNormal];

    __weak SGRLyricsStudioController *weakSelf = self;
    NSMutableArray<UIAction *> *(^actionsFor)(NSUInteger) = ^NSMutableArray<UIAction *> *(NSUInteger side) {
        SGRLyricsStudioController *page = weakSelf;
        NSMutableArray<UIAction *> *actions = [NSMutableArray array];
        NSString *selected = side == 0 ? page->_leftVoiceID : page->_rightVoiceID;
        NSString *other = side == 0 ? page->_rightVoiceID : page->_leftVoiceID;
        for (NSString *voice in page->_voices) {
            if ([voice isEqualToString:other]) continue;
            UIImage *mark = [voice isEqualToString:selected] ? [UIImage systemImageNamed:@"checkmark"] : nil;
            NSString *title = [NSString stringWithFormat:@"Voice %@", voice];
            UIAction *action = [UIAction actionWithTitle:title image:mark identifier:nil handler:^(UIAction *chosen) {
                [weakSelf selectVoice:voice forSide:side];
            }];
            [actions addObject:action];
        }
        return actions;
    };
    _leftVoiceTitle.menu = [UIMenu menuWithTitle:@"Left singer" children:actionsFor(0)];
    _rightVoiceTitle.menu = [UIMenu menuWithTitle:@"Right singer" children:actionsFor(1)];
    _leftVoiceTitle.enabled = _voices.count > 1;
    _rightVoiceTitle.enabled = _voices.count > 1;
}

- (void)selectVoice:(NSString *)voice forSide:(NSUInteger)side {
    if (!voice.length || ![_voices containsObject:voice]) return;
    if (side == 0) {
        _leftVoiceID = voice;
        if ([_rightVoiceID isEqualToString:voice]) _rightVoiceID = nil;
    } else {
        _rightVoiceID = voice;
        if ([_leftVoiceID isEqualToString:voice]) _leftVoiceID = nil;
    }
    if (!_leftVoiceID.length) {
        for (NSString *candidate in _voices) {
            if (![candidate isEqualToString:_rightVoiceID]) { _leftVoiceID = candidate; break; }
        }
    }
    if (!_rightVoiceID.length) {
        for (NSString *candidate in _voices) {
            if (![candidate isEqualToString:_leftVoiceID]) { _rightVoiceID = candidate; break; }
        }
    }
    _leftLyrics.voiceFilter = _leftVoiceID;
    _rightLyrics.voiceFilter = _rightVoiceID;
    [self refreshVoicePickerMenus];
}

- (void)updateLyricMode {
    BOOL split = _duetEnabled && _voices.count > 1;
    [_duetButton setTitle:(split ? @"Combined" : @"Split duet") forState:UIControlStateNormal];
    _combinedHost.hidden = split;
    _duetContainer.hidden = !split;
    if (split) {
        [_combinedLyrics removeFromSuperview];
        if (_leftLyrics.superview != _leftLyricsHost) [_leftLyricsHost addSubview:_leftLyrics];
        if (_rightLyrics.superview != _rightLyricsHost) [_rightLyricsHost addSubview:_rightLyrics];
    } else {
        [_leftLyrics removeFromSuperview];
        [_rightLyrics removeFromSuperview];
        if (_combinedLyrics.superview != _combinedHost) [_combinedHost addSubview:_combinedLyrics];
        _combinedLyrics.frame = _combinedHost.bounds;
    }
    NSString *trackID = SGKaraokePlayingTrack();
    NSArray<SGKaraokeLine *> *allLines = trackID.length ? SGKaraokeLinesForTrack(trackID) : nil;
    BOOL haveLines = allLines.count > 0;
    _lyricsHint.hidden = haveLines;
    [self.view setNeedsLayout];
}

- (void)toggleDuet {
    if (_voices.count < 2) return;
    _duetUserChoice = YES;
    _duetEnabled = !_duetEnabled;
    [UIView transitionWithView:_lyricsPanel duration:0.22
                       options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                    animations:^{ [self updateLyricMode]; }
                    completion:nil];
}

- (void)searchTapped {
    NSString *query = [_searchField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!query.length) {
        [_searchField becomeFirstResponder];
        return;
    }
    NSMutableCharacterSet *safe = [NSCharacterSet.alphanumericCharacterSet mutableCopy];
    [safe addCharactersInString:@"-._~"];
    NSString *encoded = [query stringByAddingPercentEncodingWithAllowedCharacters:safe];
    if (!encoded.length) return;
    NSURL *uri = [NSURL URLWithString:[@"spotify:search:" stringByAppendingString:encoded]];
    if (!uri) return;
    _searchOriginURI = SGURIString(SGPlayerState().track.URI);
    _awaitingSongSelection = YES;
    [_searchField resignFirstResponder];
    if (!SGOpenSpotifyURI(uri)) {
        _awaitingSongSelection = NO;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Spotify Search"
                                                                       message:@"Spotify could not open the search page from Lyrics Studio."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        SGPresentDark(alert);
        [SGTopController() presentViewController:alert animated:YES completion:nil];
        return;
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self searchTapped];
    return YES;
}

@end

UIViewController *SGRLyricsStudioPage(void) {
    return [SGRLyricsStudioController new];
}
