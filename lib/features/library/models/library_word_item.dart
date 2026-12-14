import 'package:battlelingual/core/constants/app_colors.dart';
import 'package:flutter/material.dart';

/// Spanish vocabulary categories matching the sample curriculum topics.
enum LibraryCategory {
  greetings,
  numbers,
  colors,
  family,
  animals,
  fruits,
  vegetables,
}

extension LibraryCategoryInfo on LibraryCategory {
  String get label {
    switch (this) {
      case LibraryCategory.greetings:
        return 'Greetings';
      case LibraryCategory.numbers:
        return 'Numbers';
      case LibraryCategory.colors:
        return 'Colors';
      case LibraryCategory.family:
        return 'Family';
      case LibraryCategory.animals:
        return 'Animals';
      case LibraryCategory.fruits:
        return 'Fruits';
      case LibraryCategory.vegetables:
        return 'Vegetables';
    }
  }

  String get spanishTitle {
    switch (this) {
      case LibraryCategory.greetings:
        return 'Saludos';
      case LibraryCategory.numbers:
        return 'Números';
      case LibraryCategory.colors:
        return 'Colores';
      case LibraryCategory.family:
        return 'Familia';
      case LibraryCategory.animals:
        return 'Animales';
      case LibraryCategory.fruits:
        return 'Frutas';
      case LibraryCategory.vegetables:
        return 'Verduras';
    }
  }

  IconData get icon {
    switch (this) {
      case LibraryCategory.greetings:
        return Icons.waving_hand_rounded;
      case LibraryCategory.numbers:
        return Icons.pin_rounded;
      case LibraryCategory.colors:
        return Icons.palette_rounded;
      case LibraryCategory.family:
        return Icons.family_restroom_rounded;
      case LibraryCategory.animals:
        return Icons.pets_rounded;
      case LibraryCategory.fruits:
        return Icons.local_florist_rounded;
      case LibraryCategory.vegetables:
        return Icons.eco_rounded;
    }
  }

  Color get accentColor {
    switch (this) {
      case LibraryCategory.greetings:
        return AppColors.accentGold;
      case LibraryCategory.numbers:
        return AppColors.highlightCyan;
      case LibraryCategory.colors:
        return AppColors.highlightMagenta;
      case LibraryCategory.family:
        return AppColors.primaryBlueLight;
      case LibraryCategory.animals:
        return AppColors.accentAmber;
      case LibraryCategory.fruits:
        return AppColors.error;
      case LibraryCategory.vegetables:
        return AppColors.success;
    }
  }
}

LibraryCategory? tryParseLibraryCategory(String topicId) {
  final normalized = topicId.trim().toLowerCase();
  for (final cat in LibraryCategory.values) {
    if (cat.name == normalized) return cat;
  }
  return null;
}

String humanizeTopicId(String topicId) {
  final parts = topicId
      .trim()
      .split(RegExp(r'[_\-\s]+'))
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}${p.substring(1)}');
  final joined = parts.join(' ');
  return joined.isEmpty ? 'Spanish Topic' : joined;
}

/// Dynamic curriculum topic supporting both built-in starter topics and
/// newly created topics published from the BattleLingual Admin Portal.
class LibraryTopic {
  static const IconData defaultFallbackIcon = Icons.menu_book_rounded;

  static const List<Color> _customAccentPalette = [
    AppColors.accentGold,
    AppColors.highlightCyan,
    AppColors.accentAmber,
    AppColors.primaryBlueLight,
    AppColors.success,
    AppColors.highlightMagenta,
  ];

  final String id;
  final String label;
  final String spanishTitle;
  final String iconImage;
  final IconData fallbackIcon;
  final Color accentColor;
  final LibraryCategory? legacyCategory;

  const LibraryTopic({
    required this.id,
    required this.label,
    required this.spanishTitle,
    this.iconImage = '',
    this.fallbackIcon = defaultFallbackIcon,
    this.accentColor = AppColors.accentGold,
    this.legacyCategory,
  });

  factory LibraryTopic.fromLegacy(
    LibraryCategory category, {
    String? label,
    String? spanishTitle,
    String iconImage = '',
  }) {
    final cleanLabel = label?.trim() ?? '';
    final cleanSpanish = spanishTitle?.trim() ?? '';
    return LibraryTopic(
      id: category.name,
      label: cleanLabel.isNotEmpty ? cleanLabel : category.label,
      spanishTitle:
          cleanSpanish.isNotEmpty ? cleanSpanish : category.spanishTitle,
      iconImage: iconImage.trim(),
      fallbackIcon: category.icon,
      accentColor: category.accentColor,
      legacyCategory: category,
    );
  }

  factory LibraryTopic.fromMetadata({
    required String id,
    String label = '',
    String spanishTitle = '',
    String iconImage = '',
  }) {
    final legacy = tryParseLibraryCategory(id);
    if (legacy != null) {
      return LibraryTopic.fromLegacy(
        legacy,
        label: label,
        spanishTitle: spanishTitle,
        iconImage: iconImage,
      );
    }
    final cleanId = id.trim();
    final cleanLabel = label.trim();
    final cleanSpanish = spanishTitle.trim();
    final colorIdx = cleanId.codeUnits.fold<int>(0, (sum, c) => sum + c) %
        _customAccentPalette.length;
    return LibraryTopic(
      id: cleanId,
      label: cleanLabel.isNotEmpty ? cleanLabel : humanizeTopicId(cleanId),
      spanishTitle: cleanSpanish.isNotEmpty ? cleanSpanish : cleanLabel,
      iconImage: iconImage.trim(),
      fallbackIcon: defaultFallbackIcon,
      accentColor: _customAccentPalette[colorIdx],
    );
  }
}

/// Immutable vocabulary item in the Spanish Library.
class LibraryWordItem {
  final String id;
  final LibraryCategory category;
  final String topicId;
  final String spanish;
  final String english;
  final String phonetic;
  final String partOfSpeech;
  final String exampleSpanish;
  final String exampleEnglish;
  final bool isMastered;

  const LibraryWordItem({
    required this.id,
    required this.category,
    this.topicId = '',
    required this.spanish,
    required this.english,
    required this.phonetic,
    required this.partOfSpeech,
    required this.exampleSpanish,
    required this.exampleEnglish,
    this.isMastered = false,
  });

  String get effectiveTopicId =>
      topicId.trim().isNotEmpty ? topicId.trim() : category.name;

  LibraryWordItem copyWith({bool? isMastered, String? topicId}) {
    return LibraryWordItem(
      id: id,
      category: category,
      topicId: topicId ?? this.topicId,
      spanish: spanish,
      english: english,
      phonetic: phonetic,
      partOfSpeech: partOfSpeech,
      exampleSpanish: exampleSpanish,
      exampleEnglish: exampleEnglish,
      isMastered: isMastered ?? this.isMastered,
    );
  }
}

/// Default Spanish vocabulary entries structured in Dart for the Library feature.
const List<LibraryWordItem> defaultSpanishLibraryWords = [
  // GREETINGS
  LibraryWordItem(
    id: 'greet_1',
    category: LibraryCategory.greetings,
    spanish: '¡Hola!',
    english: 'Hello!',
    phonetic: 'OH-lah',
    partOfSpeech: 'Greeting',
    exampleSpanish: '¡Hola! ¿Cómo estás hoy?',
    exampleEnglish: 'Hello! How are you today?',
    isMastered: true,
  ),
  LibraryWordItem(
    id: 'greet_2',
    category: LibraryCategory.greetings,
    spanish: 'Buenos días',
    english: 'Good morning',
    phonetic: 'BWEH-nohs DEE-ahs',
    partOfSpeech: 'Greeting',
    exampleSpanish: 'Buenos días, profesor.',
    exampleEnglish: 'Good morning, teacher.',
    isMastered: true,
  ),
  LibraryWordItem(
    id: 'greet_3',
    category: LibraryCategory.greetings,
    spanish: 'Buenas tardes',
    english: 'Good afternoon',
    phonetic: 'BWEH-nahs TAR-dehs',
    partOfSpeech: 'Greeting',
    exampleSpanish: 'Buenas tardes a todos.',
    exampleEnglish: 'Good afternoon, everyone.',
  ),
  LibraryWordItem(
    id: 'greet_4',
    category: LibraryCategory.greetings,
    spanish: 'Buenas noches',
    english: 'Good evening / Good night',
    phonetic: 'BWEH-nahs NOH-chehs',
    partOfSpeech: 'Greeting',
    exampleSpanish: 'Buenas noches, descansa bien.',
    exampleEnglish: 'Good night, rest well.',
  ),
  LibraryWordItem(
    id: 'greet_5',
    category: LibraryCategory.greetings,
    spanish: '¿Cómo estás?',
    english: 'How are you?',
    phonetic: 'KOH-moh ehs-TAHS',
    partOfSpeech: 'Phrase',
    exampleSpanish: 'Hola amigo, ¿cómo estás?',
    exampleEnglish: 'Hello friend, how are you?',
  ),
  LibraryWordItem(
    id: 'greet_6',
    category: LibraryCategory.greetings,
    spanish: 'Mucho gusto',
    english: 'Nice to meet you',
    phonetic: 'MOO-choh GOOS-toh',
    partOfSpeech: 'Phrase',
    exampleSpanish: 'Me llamo Elena, mucho gusto.',
    exampleEnglish: 'My name is Elena, nice to meet you.',
  ),
  LibraryWordItem(
    id: 'greet_7',
    category: LibraryCategory.greetings,
    spanish: 'Por favor',
    english: 'Please',
    phonetic: 'por fah-VOR',
    partOfSpeech: 'Expression',
    exampleSpanish: 'Un vaso de agua, por favor.',
    exampleEnglish: 'A glass of water, please.',
  ),
  LibraryWordItem(
    id: 'greet_8',
    category: LibraryCategory.greetings,
    spanish: 'Muchas gracias',
    english: 'Thank you very much',
    phonetic: 'MOO-chahs GRAH-syahs',
    partOfSpeech: 'Expression',
    exampleSpanish: 'Muchas gracias por tu ayuda.',
    exampleEnglish: 'Thank you very much for your help.',
    isMastered: true,
  ),
  LibraryWordItem(
    id: 'greet_9',
    category: LibraryCategory.greetings,
    spanish: 'De nada',
    english: "You're welcome",
    phonetic: 'deh NAH-dah',
    partOfSpeech: 'Expression',
    exampleSpanish: 'De nada, fue un placer.',
    exampleEnglish: "You're welcome, it was a pleasure.",
  ),
  LibraryWordItem(
    id: 'greet_10',
    category: LibraryCategory.greetings,
    spanish: 'Hasta luego',
    english: 'See you later',
    phonetic: 'AHS-tah LWEH-goh',
    partOfSpeech: 'Farewell',
    exampleSpanish: 'Nos vemos mañana, hasta luego.',
    exampleEnglish: 'See you tomorrow, see you later.',
  ),

  // NUMBERS
  LibraryWordItem(
    id: 'num_1',
    category: LibraryCategory.numbers,
    spanish: 'Uno',
    english: 'One (1)',
    phonetic: 'OO-noh',
    partOfSpeech: 'Number',
    exampleSpanish: 'Tengo un libro en la mochila.',
    exampleEnglish: 'I have one book in my backpack.',
    isMastered: true,
  ),
  LibraryWordItem(
    id: 'num_2',
    category: LibraryCategory.numbers,
    spanish: 'Dos',
    english: 'Two (2)',
    phonetic: 'dohs',
    partOfSpeech: 'Number',
    exampleSpanish: 'Hay dos manzanas en la mesa.',
    exampleEnglish: 'There are two apples on the table.',
  ),
  LibraryWordItem(
    id: 'num_3',
    category: LibraryCategory.numbers,
    spanish: 'Tres',
    english: 'Three (3)',
    phonetic: 'trehs',
    partOfSpeech: 'Number',
    exampleSpanish: 'Tres gatos duermen en el jardín.',
    exampleEnglish: 'Three cats are sleeping in the garden.',
  ),
  LibraryWordItem(
    id: 'num_4',
    category: LibraryCategory.numbers,
    spanish: 'Cuatro',
    english: 'Four (4)',
    phonetic: 'KWAH-troh',
    partOfSpeech: 'Number',
    exampleSpanish: 'La mesa tiene cuatro sillas.',
    exampleEnglish: 'The table has four chairs.',
  ),
  LibraryWordItem(
    id: 'num_5',
    category: LibraryCategory.numbers,
    spanish: 'Cinco',
    english: 'Five (5)',
    phonetic: 'SEEN-koh',
    partOfSpeech: 'Number',
    exampleSpanish: 'Faltan cinco minutos para empezar.',
    exampleEnglish: 'Five minutes left to begin.',
  ),
  LibraryWordItem(
    id: 'num_6',
    category: LibraryCategory.numbers,
    spanish: 'Seis',
    english: 'Six (6)',
    phonetic: 'says',
    partOfSpeech: 'Number',
    exampleSpanish: 'Compré seis naranjas dulces.',
    exampleEnglish: 'I bought six sweet oranges.',
  ),
  LibraryWordItem(
    id: 'num_7',
    category: LibraryCategory.numbers,
    spanish: 'Siete',
    english: 'Seven (7)',
    phonetic: 'SYEH-teh',
    partOfSpeech: 'Number',
    exampleSpanish: 'La semana tiene siete días.',
    exampleEnglish: 'The week has seven days.',
  ),
  LibraryWordItem(
    id: 'num_8',
    category: LibraryCategory.numbers,
    spanish: 'Ocho',
    english: 'Eight (8)',
    phonetic: 'OH-choh',
    partOfSpeech: 'Number',
    exampleSpanish: 'La clase empieza a las ocho.',
    exampleEnglish: 'Class starts at eight.',
  ),
  LibraryWordItem(
    id: 'num_9',
    category: LibraryCategory.numbers,
    spanish: 'Nueve',
    english: 'Nine (9)',
    phonetic: 'NWEH-veh',
    partOfSpeech: 'Number',
    exampleSpanish: 'Hay nueve estrellas brillantes.',
    exampleEnglish: 'There are nine bright stars.',
  ),
  LibraryWordItem(
    id: 'num_10',
    category: LibraryCategory.numbers,
    spanish: 'Diez',
    english: 'Ten (10)',
    phonetic: 'dyehs',
    partOfSpeech: 'Number',
    exampleSpanish: 'Contamos del uno al diez.',
    exampleEnglish: 'We count from one to ten.',
  ),

  // COLORS
  LibraryWordItem(
    id: 'col_1',
    category: LibraryCategory.colors,
    spanish: 'Rojo',
    english: 'Red',
    phonetic: 'ROH-hoh',
    partOfSpeech: 'Color',
    exampleSpanish: 'La rosa roja es muy bonita.',
    exampleEnglish: 'The red rose is very pretty.',
    isMastered: true,
  ),
  LibraryWordItem(
    id: 'col_2',
    category: LibraryCategory.colors,
    spanish: 'Azul',
    english: 'Blue',
    phonetic: 'ah-SOOL',
    partOfSpeech: 'Color',
    exampleSpanish: 'El cielo está azul y despejado.',
    exampleEnglish: 'The sky is blue and clear.',
  ),
  LibraryWordItem(
    id: 'col_3',
    category: LibraryCategory.colors,
    spanish: 'Amarillo',
    english: 'Yellow',
    phonetic: 'ah-mah-REE-yoh',
    partOfSpeech: 'Color',
    exampleSpanish: 'El sol brilla de color amarillo.',
    exampleEnglish: 'The sun shines yellow.',
  ),
  LibraryWordItem(
    id: 'col_4',
    category: LibraryCategory.colors,
    spanish: 'Verde',
    english: 'Green',
    phonetic: 'BEHR-deh',
    partOfSpeech: 'Color',
    exampleSpanish: 'Las hojas del árbol son verdes.',
    exampleEnglish: 'The leaves of the tree are green.',
  ),
  LibraryWordItem(
    id: 'col_5',
    category: LibraryCategory.colors,
    spanish: 'Naranja',
    english: 'Orange',
    phonetic: 'nah-RAHN-hah',
    partOfSpeech: 'Color',
    exampleSpanish: 'El atardecer tiene tonos naranja.',
    exampleEnglish: 'The sunset has orange tones.',
  ),
  LibraryWordItem(
    id: 'col_6',
    category: LibraryCategory.colors,
    spanish: 'Morado',
    english: 'Purple',
    phonetic: 'moh-RAH-doh',
    partOfSpeech: 'Color',
    exampleSpanish: 'Mi capa favorita es morada.',
    exampleEnglish: 'My favorite cloak is purple.',
  ),
  LibraryWordItem(
    id: 'col_7',
    category: LibraryCategory.colors,
    spanish: 'Rosa',
    english: 'Pink',
    phonetic: 'ROH-sah',
    partOfSpeech: 'Color',
    exampleSpanish: 'Las flores rosas huelen bien.',
    exampleEnglish: 'The pink flowers smell good.',
  ),
  LibraryWordItem(
    id: 'col_8',
    category: LibraryCategory.colors,
    spanish: 'Blanco',
    english: 'White',
    phonetic: 'BLAHN-koh',
    partOfSpeech: 'Color',
    exampleSpanish: 'Las nubes blancas flotan alto.',
    exampleEnglish: 'The white clouds float high.',
  ),
  LibraryWordItem(
    id: 'col_9',
    category: LibraryCategory.colors,
    spanish: 'Negro',
    english: 'Black',
    phonetic: 'NEH-groh',
    partOfSpeech: 'Color',
    exampleSpanish: 'El caballo negro corre rápido.',
    exampleEnglish: 'The black horse runs fast.',
  ),
  LibraryWordItem(
    id: 'col_10',
    category: LibraryCategory.colors,
    spanish: 'Dorado',
    english: 'Gold / Golden',
    phonetic: 'doh-RAH-doh',
    partOfSpeech: 'Color',
    exampleSpanish: 'El escudo dorado brilla fuerte.',
    exampleEnglish: 'The golden shield shines brightly.',
  ),

  // FAMILY
  LibraryWordItem(
    id: 'fam_1',
    category: LibraryCategory.family,
    spanish: 'La madre',
    english: 'Mother',
    phonetic: 'lah MAH-dreh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Mi madre cocina muy bien.',
    exampleEnglish: 'My mother cooks very well.',
  ),
  LibraryWordItem(
    id: 'fam_2',
    category: LibraryCategory.family,
    spanish: 'El padre',
    english: 'Father',
    phonetic: 'ehl PAH-dreh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Mi padre lee un libro antiguo.',
    exampleEnglish: 'My father reads an old book.',
  ),
  LibraryWordItem(
    id: 'fam_3',
    category: LibraryCategory.family,
    spanish: 'El hermano',
    english: 'Brother',
    phonetic: 'ehl ehr-MAH-noh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Mi hermano juega conmigo.',
    exampleEnglish: 'My brother plays with me.',
  ),
  LibraryWordItem(
    id: 'fam_4',
    category: LibraryCategory.family,
    spanish: 'La hermana',
    english: 'Sister',
    phonetic: 'lah ehr-MAH-nah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Mi hermana estudia español.',
    exampleEnglish: 'My sister studies Spanish.',
  ),
  LibraryWordItem(
    id: 'fam_5',
    category: LibraryCategory.family,
    spanish: 'El abuelo',
    english: 'Grandfather',
    phonetic: 'ehl ah-BWEH-loh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El abuelo cuenta buenas historias.',
    exampleEnglish: 'Grandfather tells great stories.',
  ),
  LibraryWordItem(
    id: 'fam_6',
    category: LibraryCategory.family,
    spanish: 'La abuela',
    english: 'Grandmother',
    phonetic: 'lah ah-BWEH-lah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'La abuela prepara té caliente.',
    exampleEnglish: 'Grandmother makes warm tea.',
  ),
  LibraryWordItem(
    id: 'fam_7',
    category: LibraryCategory.family,
    spanish: 'El hijo',
    english: 'Son',
    phonetic: 'ehl EE-hoh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Su hijo practica todos los días.',
    exampleEnglish: 'Their son practices every day.',
  ),
  LibraryWordItem(
    id: 'fam_8',
    category: LibraryCategory.family,
    spanish: 'La hija',
    english: 'Daughter',
    phonetic: 'lah EE-hah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Su hija dibuja un castillo.',
    exampleEnglish: 'Their daughter draws a castle.',
  ),
  LibraryWordItem(
    id: 'fam_9',
    category: LibraryCategory.family,
    spanish: 'El tío / La tía',
    english: 'Uncle / Aunt',
    phonetic: 'ehl TEE-oh / lah TEE-ah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Visitamos a mi tía el domingo.',
    exampleEnglish: 'We visit my aunt on Sunday.',
  ),
  LibraryWordItem(
    id: 'fam_10',
    category: LibraryCategory.family,
    spanish: 'El primo / La prima',
    english: 'Cousin',
    phonetic: 'ehl PREE-moh / lah PREE-mah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Mi primo vive en Madrid.',
    exampleEnglish: 'My cousin lives in Madrid.',
  ),

  // ANIMALS
  LibraryWordItem(
    id: 'ani_1',
    category: LibraryCategory.animals,
    spanish: 'El perro',
    english: 'Dog',
    phonetic: 'ehl PEH-rroh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El perro corre por el parque.',
    exampleEnglish: 'The dog runs through the park.',
  ),
  LibraryWordItem(
    id: 'ani_2',
    category: LibraryCategory.animals,
    spanish: 'El gato',
    english: 'Cat',
    phonetic: 'ehl GAH-toh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El gato duerme junto a la ventana.',
    exampleEnglish: 'The cat sleeps by the window.',
  ),
  LibraryWordItem(
    id: 'ani_3',
    category: LibraryCategory.animals,
    spanish: 'El pájaro',
    english: 'Bird',
    phonetic: 'ehl PAH-hah-roh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Un pájaro canta en la mañana.',
    exampleEnglish: 'A bird sings in the morning.',
  ),
  LibraryWordItem(
    id: 'ani_4',
    category: LibraryCategory.animals,
    spanish: 'El caballo',
    english: 'Horse',
    phonetic: 'ehl kah-BAH-yoh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El caballero monta su caballo.',
    exampleEnglish: 'The knight rides his horse.',
  ),
  LibraryWordItem(
    id: 'ani_5',
    category: LibraryCategory.animals,
    spanish: 'El león',
    english: 'Lion',
    phonetic: 'ehl leh-OHN',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El león ruge en la sabana.',
    exampleEnglish: 'The lion roars in the savanna.',
  ),
  LibraryWordItem(
    id: 'ani_6',
    category: LibraryCategory.animals,
    spanish: 'El pez',
    english: 'Fish',
    phonetic: 'ehl pehs',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El pez nada en el río claro.',
    exampleEnglish: 'The fish swims in the clear river.',
  ),
  LibraryWordItem(
    id: 'ani_7',
    category: LibraryCategory.animals,
    spanish: 'La tortuga',
    english: 'Turtle',
    phonetic: 'lah tor-TOO-gah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'La tortuga camina despacio.',
    exampleEnglish: 'The turtle walks slowly.',
  ),
  LibraryWordItem(
    id: 'ani_8',
    category: LibraryCategory.animals,
    spanish: 'El conejo',
    english: 'Rabbit',
    phonetic: 'ehl koh-NEH-hoh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El conejo salta sobre la hierba.',
    exampleEnglish: 'The rabbit hops over the grass.',
  ),
  LibraryWordItem(
    id: 'ani_9',
    category: LibraryCategory.animals,
    spanish: 'La mariposa',
    english: 'Butterfly',
    phonetic: 'lah mah-ree-POH-sah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'La mariposa vuela entre flores.',
    exampleEnglish: 'The butterfly flies among flowers.',
  ),
  LibraryWordItem(
    id: 'ani_10',
    category: LibraryCategory.animals,
    spanish: 'El lobo',
    english: 'Wolf',
    phonetic: 'ehl LOH-boh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El lobo aúlla bajo la luna.',
    exampleEnglish: 'The wolf howls under the moon.',
  ),

  // FRUITS
  LibraryWordItem(
    id: 'fru_1',
    category: LibraryCategory.fruits,
    spanish: 'La manzana',
    english: 'Apple',
    phonetic: 'lah mahn-SAH-nah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Como una manzana cada mañana.',
    exampleEnglish: 'I eat an apple every morning.',
  ),
  LibraryWordItem(
    id: 'fru_2',
    category: LibraryCategory.fruits,
    spanish: 'El plátano',
    english: 'Banana',
    phonetic: 'ehl PLAH-tah-noh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El plátano está muy dulce.',
    exampleEnglish: 'The banana is very sweet.',
  ),
  LibraryWordItem(
    id: 'fru_3',
    category: LibraryCategory.fruits,
    spanish: 'La naranja',
    english: 'Orange',
    phonetic: 'lah nah-RAHN-hah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El jugo de naranja es fresco.',
    exampleEnglish: 'The orange juice is fresh.',
  ),
  LibraryWordItem(
    id: 'fru_4',
    category: LibraryCategory.fruits,
    spanish: 'La fresa',
    english: 'Strawberry',
    phonetic: 'lah FREH-sah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Las fresas rojas son deliciosas.',
    exampleEnglish: 'The red strawberries are delicious.',
  ),
  LibraryWordItem(
    id: 'fru_5',
    category: LibraryCategory.fruits,
    spanish: 'La uva',
    english: 'Grape',
    phonetic: 'lah OO-bah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Las uvas moradas están maduras.',
    exampleEnglish: 'The purple grapes are ripe.',
  ),
  LibraryWordItem(
    id: 'fru_6',
    category: LibraryCategory.fruits,
    spanish: 'La piña',
    english: 'Pineapple',
    phonetic: 'lah PEE-nyah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'La piña tropical tiene buen sabor.',
    exampleEnglish: 'The tropical pineapple tastes great.',
  ),
  LibraryWordItem(
    id: 'fru_7',
    category: LibraryCategory.fruits,
    spanish: 'La sandía',
    english: 'Watermelon',
    phonetic: 'lah sahn-DEE-ah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Comemos sandía en el verano.',
    exampleEnglish: 'We eat watermelon in the summer.',
  ),
  LibraryWordItem(
    id: 'fru_8',
    category: LibraryCategory.fruits,
    spanish: 'El mango',
    english: 'Mango',
    phonetic: 'ehl MAHN-goh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El mango maduro es suave.',
    exampleEnglish: 'The ripe mango is soft.',
  ),
  LibraryWordItem(
    id: 'fru_9',
    category: LibraryCategory.fruits,
    spanish: 'La pera',
    english: 'Pear',
    phonetic: 'lah PEH-rah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Esta pera verde está jugosa.',
    exampleEnglish: 'This green pear is juicy.',
  ),
  LibraryWordItem(
    id: 'fru_10',
    category: LibraryCategory.fruits,
    spanish: 'El limón',
    english: 'Lemon / Lime',
    phonetic: 'ehl lee-MOHN',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Agrega limón a la limonada.',
    exampleEnglish: 'Add lemon to the lemonade.',
  ),

  // VEGETABLES
  LibraryWordItem(
    id: 'veg_1',
    category: LibraryCategory.vegetables,
    spanish: 'La zanahoria',
    english: 'Carrot',
    phonetic: 'lah sah-nah-OH-ryah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'La zanahoria es crujiente.',
    exampleEnglish: 'The carrot is crunchy.',
  ),
  LibraryWordItem(
    id: 'veg_2',
    category: LibraryCategory.vegetables,
    spanish: 'El tomate',
    english: 'Tomato',
    phonetic: 'ehl toh-MAH-teh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El tomate rojo va en la ensalada.',
    exampleEnglish: 'The red tomato goes in the salad.',
  ),
  LibraryWordItem(
    id: 'veg_3',
    category: LibraryCategory.vegetables,
    spanish: 'La papa',
    english: 'Potato',
    phonetic: 'lah PAH-pah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Preparamos sopa de papa caliente.',
    exampleEnglish: 'We make hot potato soup.',
  ),
  LibraryWordItem(
    id: 'veg_4',
    category: LibraryCategory.vegetables,
    spanish: 'La cebolla',
    english: 'Onion',
    phonetic: 'lah seh-BOH-yah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'Corta la cebolla en trozos.',
    exampleEnglish: 'Chop the onion into pieces.',
  ),
  LibraryWordItem(
    id: 'veg_5',
    category: LibraryCategory.vegetables,
    spanish: 'La lechuga',
    english: 'Lettuce',
    phonetic: 'lah leh-CHOO-gah',
    partOfSpeech: 'Noun',
    exampleSpanish: 'La lechuga fresca está verde.',
    exampleEnglish: 'The fresh lettuce is green.',
  ),
  LibraryWordItem(
    id: 'veg_6',
    category: LibraryCategory.vegetables,
    spanish: 'El brócoli',
    english: 'Broccoli',
    phonetic: 'ehl BROH-koh-lee',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El brócoli al vapor es saludable.',
    exampleEnglish: 'Steamed broccoli is healthy.',
  ),
  LibraryWordItem(
    id: 'veg_7',
    category: LibraryCategory.vegetables,
    spanish: 'El pepino',
    english: 'Cucumber',
    phonetic: 'ehl peh-PEE-noh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El pepino frío refresca mucho.',
    exampleEnglish: 'Cold cucumber is very refreshing.',
  ),
  LibraryWordItem(
    id: 'veg_8',
    category: LibraryCategory.vegetables,
    spanish: 'El maíz',
    english: 'Corn',
    phonetic: 'ehl mah-EES',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El maíz dorado crece en el campo.',
    exampleEnglish: 'Golden corn grows in the field.',
  ),
  LibraryWordItem(
    id: 'veg_9',
    category: LibraryCategory.vegetables,
    spanish: 'El pimiento',
    english: 'Bell pepper',
    phonetic: 'ehl pee-MYEHN-toh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El pimiento dulce da buen color.',
    exampleEnglish: 'Bell pepper adds great color.',
  ),
  LibraryWordItem(
    id: 'veg_10',
    category: LibraryCategory.vegetables,
    spanish: 'El ajo',
    english: 'Garlic',
    phonetic: 'ehl AH-hoh',
    partOfSpeech: 'Noun',
    exampleSpanish: 'El ajo da aroma a la comida.',
    exampleEnglish: 'Garlic gives aroma to the meal.',
  ),
];
