class AssetPaths {
  AssetPaths._();

  // BACKGROUNDS

  static const String lobbyBackground =
      'assets/images/backgrounds/lobby_bg.png';

  static const String loadingBackground =
      'assets/images/backgrounds/splash.png';

  // SVG

  static const String googleIcon = 'assets/images/icons/google_logo.svg';
  static const String profileImage = 'assets/images/icons/sample_user.png';
  static const String hpIcon = 'assets/images/icons/heart_icon.svg';
  static const String shieldIcon = 'assets/images/icons/shield_icon.svg';
  static const String swordIcon = 'assets/images/icons/sword_icon.svg';

  // UI

  static const String gameLogo = 'assets/images/ui_elements/game_logo.png';
  static const String settingsButton =
      'assets/images/ui_elements/settings_btn.png';
  static const String shopButton = 'assets/images/ui_elements/shop_btn.png';
  static const String achievementsButton =
      'assets/images/ui_elements/achievements_btn.png';
  static const String playButton = 'assets/images/ui_elements/play_btn.png';
  static const String upgradeButton =
      'assets/images/ui_elements/upgrade_btn.png';
  static const String libraryButton =
      'assets/images/ui_elements/library_btn.png';
  static const String coinIcon = 'assets/images/ui_elements/coin.png';
  static const String gemIcon = 'assets/images/ui_elements/gem.png';
  static const String expIcon = 'assets/images/ui_elements/exp.png';
  static const String coinPanel = 'assets/images/ui_elements/coin_panel.png';
  static const String gemPanel = 'assets/images/ui_elements/gem_panel.png';
  static const String arrowLeft = 'assets/images/ui_elements/arrow_left.png';
  static const String arrowRight = 'assets/images/ui_elements/arrow_right.png';
  static const String backButton = 'assets/images/ui_elements/back_btn.png';
  static const String defeatBanner =
      'assets/images/ui_elements/defeat_banner.png';
  static const String joystick = 'assets/images/ui_elements/joystick.png';
  static const String victoryBanner =
      'assets/images/ui_elements/victory_banner.png';

  // HERO STANDING GIFS

  static const String heroAldricGif =
      'assets/images/hero/hero_gif/Aldric-standing.gif';
  static const String heroRyoGif =
      'assets/images/hero/hero_gif/Ryo-standing.gif';
  static const String heroRavenGif =
      'assets/images/hero/hero_gif/Raven-standing.gif';
 
  // GAMEPLAY SPRITESHEETS HERO
  static const String heroAldricWalkSheet =
      'assets/images/gameplay/hero_aldric_walk.png';
  static const String heroAldricRestSheet =
      'assets/images/gameplay/hero_aldric_rest.png';
  static const String heroAldricAttackSheet =
      'assets/images/gameplay/hero_aldric_attack.png';
  static const String heroRyoWalkSheet =
      'assets/images/gameplay/hero_ryo_walk.png';
  static const String heroRyoRestSheet =
      'assets/images/gameplay/hero_ryo_rest.png';
  static const String heroRyoAttackSheet =
      'assets/images/gameplay/hero_ryo_attack.png';
  static const String heroRavenWalkSheet =
      'assets/images/gameplay/hero_raven_walk.png';
  static const String heroRavenRestSheet =
      'assets/images/gameplay/hero_raven_rest.png';
  static const String heroRavenAttackSheet =
      'assets/images/gameplay/hero_raven_attack.png';

  // GAMEPLAY SPRITESHEETS MONSTERS
  static const String miniMonsterStandSheet =
      'assets/images/gameplay/mini_monster_stand.png';
  static const String miniMonsterDefeatedSheet =
      'assets/images/gameplay/mini_monster_defeated.png';
  static const String bossMonsterStandSheet =
      'assets/images/gameplay/boss_monster_stand.png';
  static const String bossMonsterDefeatedSheet =
      'assets/images/gameplay/boss_monster_defeated.png';

  // TILED MAPS (6 crisp Large Biome maps)

  static const String grasslandMapTmx =
      'assets/map/grassland/grassland.tmx';
  static const String autumnMapTmx =
      'assets/map/autumn_vale/autumn_vale.tmx';
  static const String desertMapTmx =
      'assets/map/desert_dunes/desert_dunes.tmx';
  static const String iceMapTmx =
      'assets/map/frost_peaks/frost_peaks.tmx';
  static const String swampMapTmx =
      'assets/map/misty_swamp/misty_swamp.tmx';
  static const String skyKingdomMapTmx =
      'assets/map/sky_kingdom/sky_kingdom.tmx';

  // AUDIO SFX

  static const String sfxClick = 'assets/audio/sfx/click.mp3';
  static const String sfxSelect = sfxClick;
  static const String sfxToggleLeft = sfxClick;
  static const String sfxToggleRight = sfxClick;
  static const String sfxError = 'assets/audio/sfx/error.wav';
  static const String sfxUpgrade = 'assets/audio/sfx/upgrade.wav';
  static const String sfxVictory = 'assets/audio/sfx/victory.wav';
  static const String sfxGameOver = 'assets/audio/sfx/game_over.wav';
  static const String sfxPlusHp = 'assets/audio/sfx/plus_hp.wav';
  static const String sfxWind = 'assets/audio/sfx/Wind effects 5.wav';

  static const List<String> sfxHeroAttackCycle = [
    'assets/audio/sfx/heroo_attack.wav',
    'assets/audio/sfx/herro_attack2.wav',
  ];
  static const String sfxHeroHit = 'assets/audio/sfx/hero_hit.wav';
  static const List<String> sfxGruntCycle = [
    'assets/audio/sfx/grunt1.wav',
    'assets/audio/sfx/grunt2.wav',
  ];
  static const String sfxPigGrunt = 'assets/audio/sfx/piggrunt2.wav';
  static const String sfxMonsterAttack = 'assets/audio/sfx/monster_attack.wav';
  static const List<String> sfxMiniMonsterCycle = [
    'assets/audio/sfx/mini_monster1.wav',
    'assets/audio/sfx/mini_monsters2.wav',
  ];
  static const List<String> sfxMonsterHitCycle = [
    'assets/audio/sfx/monster_hit.wav',
    'assets/audio/sfx/monster_hit2.wav',
    'assets/audio/sfx/monster_hit3.wav',
  ];
  static const List<String> sfxMonsterDefeatedCycle = [
    'assets/audio/sfx/monster_defeated.wav',
    'assets/audio/sfx/monster_defeated1.wav',
    'assets/audio/sfx/monster_defeated2.wav',
  ];
  static const List<String> sfxStepClothCycle = [
    'assets/audio/sfx/step_cloth1.ogg',
    'assets/audio/sfx/step_cloth2.ogg',
    'assets/audio/sfx/step_cloth3.ogg',
    'assets/audio/sfx/step_cloth4.ogg',
  ];
  static const List<String> sfxStepLeatherCycle = [
    'assets/audio/sfx/step_lth1.ogg',
    'assets/audio/sfx/step_lth2.ogg',
    'assets/audio/sfx/step_lth33.ogg',
    'assets/audio/sfx/step_lth4.ogg',
  ];
  static const List<String> sfxStepMetalCycle = [
    'assets/audio/sfx/step_metal.ogg',
    'assets/audio/sfx/step_metal (2).ogg',
    'assets/audio/sfx/step_metal (3).ogg',
    'assets/audio/sfx/step_metal (4).ogg',
  ];

  // AUDIO MUSIC (LOBBY ONLY)

  static const String musicNewSunrise = 'assets/audio/music/New Sunrise.wav';
  static const String musicTownTheme = 'assets/audio/music/TownTheme.mp3';
  static const String musicTadUnexplored =
      'assets/audio/music/tad_-_unexplored_-_expanded_1_by_bo_jingles.mp3';

  // AUDIO MAP AMBIENCE (IN-GAME ONLY)

  static const String ambienceForest =
      'assets/audio/map_bg_misc/Forest_Ambience.mp3';
  static const String ambienceMagical =
      'assets/audio/map_bg_misc/magical.mp3';
  static const String ambienceObserving =
      'assets/audio/map_bg_misc/ObservingTheStar.ogg';
  static const String musicForestAmbience = ambienceForest;
}
