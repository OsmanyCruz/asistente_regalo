/// Textos narrativos de las misiones familiares y de la carta de Santa.
class M {
  M._();

  // ---------------- Primer intento de localización ----------------
  static const radar = [
    '📡 Conectando con el Polo Norte…',
    '📞 Consultando con Santa…',
    '🛰️ Buscando tu regalo…',
  ];
  static const located = '📍 ¡REGALO LOCALIZADO!';
  static const errorBig = '🚨 ¡ERROR! ¡ERROR! ¡ERROR!';
  static const blocked = '🔒 UBICACIÓN BLOQUEADA.';
  static const whatsGoingOn = [
    '¿Pero qué está pasando? 🤨',
    '¡Si ya habíamos hecho todas las pruebas!',
  ];
  static const message = '📩 Acabamos de recibir un mensaje del Polo Norte.';
  static const openMessage = '✉️ ABRIR MENSAJE';

  // ---------------- Carta de Santa ----------------
  static const letter = [
    '🎅 ¡Ho, ho, ho!',
    'Querida Agustina:',
    'Sé que has superado todas las pruebas y que estás deseando descubrir tu regalo.',
    'Pero este año quiero que compartas un poquito de la magia de la Navidad con tu familia.',
    'Por eso he preparado seis misiones muy especiales.',
    'Cada vez que completes una, descubrirás la siguiente.',
    'Cuando termines todas, podrás conocer la ubicación de tu regalo.',
    'Con cariño,',
    'Santa Claus. 🎅',
  ];
  static const accept = '🎄 ¡ACEPTO EL DESAFÍO!';

  static const next = '➜ SEGUIR';
  static const goButton = '¡VAMOS! ➜';

  // ---------------- Aviso antes de empezar ----------------
  static const briefing = [
    'Antes de empezar, una regla importante: 📋',
    'Cada misión solo termina cuando un familiar la confirma poniendo su dedo en la pantalla. 👆',
    '¡Así que no valen las trampas! 😄',
  ];
  static const briefingButton = '👍 ¡ENTENDIDO!';

  // ---------------- Mapa ----------------
  static const mapTitle = '🎄 LAS MISIONES SECRETAS DE SANTA';
  static String progress(int n) => '$n de 6 misiones completadas';
  static const noCheating = [
    '¡Eyyyy! Nada de hacer trampa. 😂',
    'Primero tienes que completar la misión anterior.',
  ];
  static const lastUnlocked = '🔓 ¡ÚLTIMA MISIÓN DESBLOQUEADA!';
  static const allDone = [
    '¡FELICIDADES, AGUSTINA! 🥳',
    'Has completado las seis misiones de Santa.',
  ];

  // ---------------- Confirmación común ----------------
  static const confirmTitle = 'CONFIRMACIÓN FAMILIAR';
  static const lifted = ['Sin prisa, ¡puedes seguir cuando quieras! 😊'];
  static const done = '✅ MISIÓN CUMPLIDA';

  // ---------------- Misión 1: papá ----------------
  static const m1Label = '💋 MISIÓN 1';
  static const m1Title = 'UN BESITO PARA EL PAPÁ';
  static const m1Lines = [
    '¡Comencemos con algo facilito!',
    'Busca a el papá y dale un beso enorme en la mejilla.',
    '¡De esos que suenan MUAAAAAC!',
  ];
  static const m1Prompt =
      'Papá, coloca tu dedo aquí para confirmar que recibiste tu besito.';
  static const m1Scan = 'Comprobando nivel de cariño…';
  static const m1Done = '✅ ¡BESITO CONFIRMADO!';
  static const m1Success = [
    'El papá acaba de recibir un regalo de Navidad. ❤️',
  ];

  // ---------------- Misión 2: Lela ----------------
  static const m2Label = '🥰 MISIÓN 2';
  static const m2Title = 'UN ABRAZO PARA LA LELA';
  static const m2Lines = [
    'La siguiente misión requiere mucho, pero MUCHO cariño.',
    'Busca a la Lela y dale un abrazo gigante durante 10 segundos.',
  ];
  static const m2Button = '⏱️ COMENZAR ABRAZO';
  static const m2Go = '¡ABRAZO!';
  static const m2TimeUp = [
    '¡Tiempo!',
    'Aunque, si quieres, puedes quedarte un ratito más. ❤️',
  ];
  static const m2Again = '🔁 Repetir abrazo';
  static const m2Next = '✅ ¡ABRAZO LISTO!';
  static const m2Prompt = 'Lela, coloca tu dedo aquí para confirmar la misión.';
  static const m2Scan = 'Calculando tamaño del abrazo…';
  static const m2Done = '✅ ¡ABRAZO CONFIRMADO!';

  // ---------------- Misión 3: tía Javi ----------------
  static const m3Label = '💃 MISIÓN 3';
  static const m3Title = 'A BAILAR CON LA TÍA JAVI';
  static const m3Lines = [
    '¡Llegó el momento de demostrar esos pasos de baile!',
    'Busca a la tía Javi.',
    'Las dos tendrán que bailar hasta que termine la música.',
    '¡Y nada de quedarse quietas! 😂',
  ];
  static const m3Button = '🎵 ¡QUE EMPIECE LA FIESTA!';
  static const m3Go = '¡A BAILAR!';
  static const m3Applause = [
    '¡ESPECTACULAR! 🥳',
    'Acabamos de descubrir a la nueva pareja estrella de la pista. 💃',
  ];
  static const m3Band = '¡AGUSTINA & JAVI!';
  static const m3Again = '🔁 Repetir baile';
  static const m3Next = '✅ ¡BAILE TERMINADO!';
  static const m3Prompt = 'Tía Javi, confirma que sobreviviste al baile.';
  static const m3Scan = 'Analizando pasos de baile…';
  static const m3Done = '✅ ¡BAILE CONFIRMADO!';

  // ---------------- Misión 4: mamá ----------------
  static const m4Lines = [
    '🚨 ¡ATENCIÓN!',
    'Esta misión es ultrasecreta.',
    'Que mamá no vea la pantalla.',
  ];
  static const m4Button = '🤫 ¡YA NO ESTÁ MIRANDO!';
  static const m4Spy = [
    'Acércate lentamente a mamá…',
    'Muy lentamente…',
    'Que no sospeche nada…',
  ];
  static const m4Big = '¡Y DALE UNA MORDIDITA DE MENTIRA! 😂';
  static const m4Small = '¡Solo de mentira, sin morder de verdad!';
  static const m4Lead = 'JAJAJAJAJA 😂';
  static const m4Prompt =
      'Mamá, si todavía estás en condiciones de hacerlo, coloca tu dedo aquí.';
  static const m4Scan = 'Comprobando estado de mamá…';
  static const m4Done = '✅ ¡MAMÁ HA SOBREVIVIDO!';

  // ---------------- Misión 5: cachipún ----------------
  static const m5Label = '⚔️ MISIÓN 5';
  static const m5Title = 'EL DUELO DEFINITIVO';
  static const m5Lines = [
    'Ha llegado el momento de enfrentarte a un poderoso rival…',
    'Una leyenda…',
    'Un hombre temido por generaciones…',
    'El mismísimo campeón mundial de…',
  ];
  static const m5Big = '¡CACHIPÚN!';
  static const m5Vs = ['AGUSTINA', 'VS.', 'TÍO MARCE'];
  static const m5Next = '⚔️ ¡SEGUIR!';
  static const m5Rule = 'Debes jugar al cachipún hasta conseguir ganarle.';
  static const m5Start = '⚔️ ¡QUE COMIENCE EL DUELO!';
  static String round(int n) => 'RONDA $n';
  static const won = '🏆 ¡YA GANÉ!';
  static const m5Playing = '¡A JUGAR! ✊ ✋ ✌️';
  static const lost = '😭 PERDÍ';
  static const tie = '🤝 EMPATAMOS';
  static const lostLines = [
    '¡NOOOOOO! 😱',
    '¡No podemos permitir que el tío Marce se salga con la suya!',
  ];
  static const revenge = '¡REVANCHA!';
  static const another = '🔥 OTRA RONDA';
  static const tieLines = ['¡Esto está muy reñido!', '¡Otra vez!'];
  static const tieButton = '🤝 DESEMPATE';
  static const champion = '🏆 ¡TENEMOS UNA NUEVA CAMPEONA!';
  static const championLines = [
    'Lo siento, tío Marce…',
    'Tu reinado ha terminado. 😂',
  ];
  static const m5Prompt =
      'Tío Marce, coloca tu dedo aquí para aceptar tu derrota con dignidad.';
  static const m5Scan = 'Procesando derrota del tío Marce…';
  static const m5Done = '✅ ¡DERROTA DEL TÍO MARCE CONFIRMADA!';

  // ---------------- Misión 6: la misión imposible ----------------
  static const m6Warning = [
    '⚠️ ADVERTENCIA',
    'Estás a punto de enfrentarte a la misión más difícil de todas.',
    'Una misión que muchos han intentado…',
    'Pero que nadie ha conseguido completar.',
    '¿Estás preparada?',
  ];
  static const m6Ready = '💪 ¡NACÍ PREPARADA!';
  static const m6Suspense = [
    'Para esta misión necesitarás mucha concentración…',
    'Muchísima paciencia…',
    'Y, sobre todo…',
  ];
  static const m6Imagination = '¡MUCHA IMAGINACIÓN!';
  static const m6Last = 'Tu última misión es…';
  static const m6Reveal = '¡PEINAR A OSMANY! 😂';
  static const m6Bald = '😂 ¡PERO SI ES CALVO!';
  static const m6Accept = '🫡 ¡MISIÓN ACEPTADA!';
  static const m6Shock = ['¿¡QUÉÉÉÉÉ!? 😱', 'Espera, voy a comprobarlo…'];
  static const m6Search = [
    '🔍 Buscando cabello…',
    '🔍 Ampliando búsqueda…',
    '🔬 Activando microscopio…',
  ];
  static const m6Error = '❌ ERROR 404: CABELLO NO ENCONTRADO.';
  static const m6After = [
    'Bueno… Santa dijo que había que peinarlo.',
    '¡Y las órdenes de Santa se cumplen! 😂',
    'Haz lo que puedas.',
  ];
  static const m6Try = '😂 ¡LO INTENTARÉ!';

  // ---------------- Peluquería Agustina ----------------
  static const salon = '✂️ PELUQUERÍA AGUSTINA';
  static const card = [
    ('Cliente', 'Osmany'),
    ('Tipo de cabello', 'Misterioso'),
    ('Cantidad de cabello', 'En investigación'),
    ('Dificultad', 'Imposible'),
    ('Resultado esperado', 'Un milagro navideño'),
  ];
  static const salonLines = [
    'Utiliza tus manos para hacerle el mejor peinado de su vida.',
    '¡Tienes total libertad artística!',
    'Aunque seguramente terminarás rapidito. 😂',
  ];
  static const salonDone = '✅ ¡PEINADO TERMINADO!';
  static const m6Prompt =
      'Osmany, coloca tu dedo aquí para confirmar que estás satisfecho con tu nuevo peinado.';
  static const m6Scan = 'Verificando peinado…';
  static const m6ScanDone = '✅ ¡PEINADO RECIBIDO!';
  static const m6Analysis = [
    '🔍 Analizando resultado…',
    '✨ Comprobando brillo…',
    '💇 Contando cabellos…',
  ];
  static const m6Perfect = '🏆 ¡PEINADO PERFECTO!';
  static const m6Success = ['¡Ni un pelo fuera de lugar! 😂'];

  // ---------------- Localización definitiva ----------------
  static const unlocked = '🔓 Ubicación desbloqueada.';
  static const updating = '📡 Actualizando ubicación del regalo…';
  static const distances = [
    '100 metros…',
    '50 metros…',
    '20 metros…',
    '10 metros…',
    '5 metros…',
    '2 metros…',
  ];
  static const distanceLabel = 'Distancia aproximada:';
  static const distanceFinal = 'MENOS DE 1 METRO';

  // ---------------- Mensaje emotivo ----------------
  static const emotional = [
    '¿Sabes una cosa?',
    'La última misión no fue elegida por casualidad.',
    'Necesitábamos que estuvieras justo al lado de una persona muy especial.',
    'Una persona que preparó toda esta aventura pensando en ti.',
    'Porque le encanta verte sonreír y porque eres alguien muy, muy especial para él. ❤️',
  ];
  static const noHair = ['Y aunque no tenga mucho pelo…'];
  static const loveYou = 'Te quiere muchísimo. ❤️';
  static const ending = [
    'Ahora deja de mirar la pantalla…',
    'Mira a Osmany…',
    'Y pregúntale:',
  ];

  static const question = '¿Cuál es mi regalo? 🎁';
  static const merry = '🎄 ¡FELIZ NAVIDAD, AGUSTINA! 🎄';
}
