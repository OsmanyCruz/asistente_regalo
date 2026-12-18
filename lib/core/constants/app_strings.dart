/// Todos los textos narrativos, centralizados para editarlos fácilmente.
class S {
  S._();

  static const appName = 'Una sorpresa para Agustina';

  // ---------------- Dinámica 1 ----------------
  static const giftIntro = [
    '¡Hola, Agustina! 👋',
    'Hemos recibido un paquete MUY especial… 🎁',
    'Pero tenemos un pequeño problema…',
    'No sabemos a quién entregárselo. 🤔',
  ];
  static const giftQuestion = '¿Quién crees que debería recibirlo?';
  static const optMe = '🎀 A mí';
  static const optMom = '👩 A mi mamá';
  static const optOsmany = '😎 A Osmany';

  static const runawayMessages = [
    'Uy, casi. 😂',
    'Tienes que ser más rápida.',
    '¿Y si mejor se lo damos a tu mamá? 🤔',
    'JAJAJAJA, me estoy entreteniendo mucho.',
    '¡Vale, vale! Esta vez te dejo. 😄',
  ];

  static const momChoice = [
    '🥹 ¡Qué hija tan generosa!',
    'Vamos a avisarle a tu mamá…',
  ];
  static const calling = '📞 Llamando…';
  static const momReply = [
    'Tu mamá dice que mejor te lo quedes tú.',
    '¡Vuelve a intentarlo!',
  ];
  static const retry = 'VOLVER A INTENTARLO';

  static const osmanyChoice = [
    '😎 ¡EXCELENTE DECISIÓN!',
    'Se nota que eres una niña muy inteligente.',
    'Consultando disponibilidad…',
  ];
  static const osmanyReject = [
    '❌ Solicitud rechazada.',
    'Osmany ya es demasiado feliz teniéndote a ti. ❤️',
  ];

  static const giftWin = [
    '¡POR FIN! 🙄',
    'Pensé que íbamos a estar aquí hasta el próximo año.',
    'Bueno, entonces el regalo es para ti…',
    'Pero eso no significa que te lo vaya a entregar tan fácilmente. 😈',
  ];
  static const giftWinButton = '¿CÓMO QUE NO? 😳';

  // ---------------- Dinámica 2 ----------------
  static const captchaIntro = [
    '¡Espera un poquito! ✋',
    '¿Y si eres tu mamá haciéndose pasar por ti para robarte el regalo? 🤨',
    'Vamos a comprobarlo…',
  ];
  static const captchaQuestion =
      'Selecciona todas las fotos donde aparezca la persona más guapa de todos ellos.';
  static const verify = 'VERIFICAR';
  static const captchaAgustina = [
    '¡Uyyyy! Estás muy cerca. 👀',
    'Eres muy, muy guapa, pero hay alguien que se cree más guapo todavía. 😂',
    '¡Inténtalo otra vez!',
  ];
  static const captchaMama = [
    '¡Uyyyy, casi! 🤭',
    'Tu mamá es muy guapa, pero hay alguien más guapo todavía.',
    '¡Inténtalo otra vez!',
  ];
  static const captchaAll = [
    '¡Es verdad que son una familia muy guapa! ❤️',
    'Pero esta vez tienes que elegir a una sola persona.',
  ];
  static const captchaIncomplete = [
    '¡Mmmmm! Creo que todavía falta algo. 👀',
    'Mira bien todas las fotos e inténtalo otra vez.',
  ];
  static const captchaWrong = [
    '¡Mmmmm! Esa es famosa, pero no es la persona más guapa de todos ellos. 😂',
    'Mira bien todas las fotos e inténtalo otra vez.',
  ];
  static const captchaEmpty = '¡Primero tienes que elegir alguna foto! 😂';
  static const captchaHint = [
    'Te voy a dar una pequeña pista… 🤫',
    '¿Quién hizo esta página? 😏',
  ];
  static const captchaTryAgain = 'VOLVER A MIRAR';
  static const captchaWin = [
    '¡SIIIIIIII! 🥳',
    '¡RESPUESTA CORRECTA!',
    'Osmany es el más guapo de todos ellos. 😎',
    '¡Y seguramente del mundo entero!',
  ];
  static const captchaSecret = [
    'Bueno… entre tú y yo… 🤫',
    'Osmany me obligó a poner eso.',
    'En realidad, la más guapa eres tú. ❤️',
    '¡Pero que quede entre nosotros!',
  ];
  static const keepSecret = '🤐 GUARDARÉ EL SECRETO';

  // ---------------- Transición: del CAPTCHA al videojuego ----------------
  static const challengeSuspicion = [
    '¡Espera un momento! 🤔',
    'Acabo de darme cuenta de algo…',
    'Tu mamá también habría elegido todas las fotos de Osmany.',
    '¡Si es que es demasiado guapo! 😂',
    'Así que todavía no estoy seguro de que seas Agustina.',
  ];
  static const challengeFunnyWord = 'guapo';
  static const challengeIdea = '💡 ¡YA SÉ!';
  static const challengeHint = [
    'Hay algo que Agustina hace muchísimo mejor que su mamá…',
  ];
  static const challengeGames = '¡JUGAR VIDEOJUEGOS! 🎮';
  static const challengeDare = [
    'Tengo un juego que estoy segurísimo de que tu mamá no podría superar.',
    '¿Te atreves?',
  ];
  static const challengeEasy = '😎 ¡ESO ESTÁ FACILÍSIMO!';

  // ---------------- Dinámica 4: verificación de identidad ----------------
  static const identityIntro = ['¡Te prometo que esta es la última vez! 🤞'];
  static const identityTitle = 'VERIFICACIÓN DE IDENTIDAD';
  static const identityInstruction =
      'Coloca tu dedo sobre el escáner y no lo levantes.';
  static const identityMessages = [
    (0.2, '🔍 Analizando huella digital…'),
    (0.4, '🧬 Comprobando identidad…'),
    (0.6, '🍫 Detectando restos de Nutella…'),
    (0.8, '🎮 Detectando exceso de Roblox…'),
    (1.0, '🎵 Niveles de K-pop extremadamente altos…'),
  ];
  static const identityDone = '✅ ¡IDENTIDAD CONFIRMADA!';
  static const identityLifted = [
    '¡Eyyyy! ¿A dónde va ese dedito? 😂',
    '¡Todavía no termino!',
  ];
  static const identityResult = ['¡Ahora sí!', 'No tengo ninguna duda.'];
  static const identityBig = '¡ERES AGUSTINA! 🥳';
  static const toldYou = '¡TE LO DIJE! 🙄';

  // ---------------- Dinámica 4: detector de mamá ----------------
  static const momIntro = [
    'Bueno, Agustina…',
    'Ya sabemos que eres tú.',
    'Pero antes de entregarte tu regalo necesitamos asegurarnos de que otra persona muy importante esté cerca.',
  ];
  static const momBig = '¡TU MAMÁ! ❤️';
  static const momExpert =
      'Por suerte, sabemos que eres toda una experta en llamarla. 😂';
  static const me = '¿YO? 👀';
  static const momCount = [
    '¡Sí, tú!',
    'Según nuestros registros, has dicho la palabra mamá exactamente…',
  ];
  static const momStillCounting = '¡Y todavía seguimos contando! 😂';
  static const momWords = [
    '¡Mamá!',
    '¡Mamááá!',
    '¡MAMÁÁÁÁÁ!',
    '¡¡¡MAMÁÁÁÁÁÁÁÁÁ!!!',
  ];
  static const momPrepare = [
    'Vamos a poner a prueba ese talento.',
    'Cuando estés lista, llama a tu mamá como lo haces siempre.',
  ];
  static const activate = '🎙️ ACTIVAR DETECTOR';
  static const micCalibrating = 'Preparando el detector…';
  static const micListening = '👂 Escuchando… ¡llama a mamá!';
  static const micNoSound = ['¿Hola? 👀', '¿Sigues ahí?'];
  static const micLow = [
    'Mmmmm…',
    'Creo que mamá todavía no te ha escuchado. 🤭',
  ];
  static const micFound = [
    '📡 Buscando a mamá…',
    '🔎 Analizando respuesta…',
    '¡Un momento!',
  ];
  static const momCallBig = '¡MAMÁ! ¡SI ESTÁS LEYENDO ESTO, TE NECESITAMOS! 😂';
  static const momScanAsk =
      'Por favor, coloca tu dedo sobre el escáner para confirmar que estás aquí.';
  static const momScanTitle = 'VERIFICACIÓN DE MAMÁ';
  static const momScanInstruction = 'Mamá, coloca tu dedo aquí. 👇';
  static const momScanMessages = [
    (0.2, '🔍 Analizando huella de mamá…'),
    (0.4, '❤️ Detectando amor infinito…'),
    (0.6, '⏳ Calculando nivel de paciencia…'),
    (1.0, '⚠️ ¡El nivel de paciencia supera nuestros límites!'),
  ];
  static const momScanDone = '✅ ¡MAMÁ CONFIRMADA!';
  static const momScanLifted = [
    '¡Un poquito más, mamá! 😂',
    '¡Ya casi terminamos!',
  ];
  static const patience = 'Nivel de paciencia';
  static const perfect = '¡Perfecto! ✅';
  static const agustinaHere = '✅ Agustina está aquí.';
  static const momAlso = '✅ Mamá también.';
  static const allHere = [
    'Ya tenemos a todas las personas que necesitamos para esta sorpresa. ❤️',
  ];
  static const almost = ['Bueno… casi todas. 👀'];
  static const missing = [
    'Todavía nos falta encontrar a alguien que tiene algo muy especial para ti.',
  ];
  static const micFallback = [
    '¡Ups! Creo que mi detector se ha quedado dormido. 😴',
    'Vamos a hacerlo de otra manera.',
    'Llama a tu mamá y cuando esté contigo pulsa este botón.',
  ];
  static const momHere = '❤️ ¡MAMÁ YA ESTÁ AQUÍ!';

  // ---------------- Dinámica 5: minijuego ----------------
  static const gameIntro = [
    '¡Está lloviendo Nutella!',
    'Y necesitamos que alguien la salve.',
  ];
  static const gameInstructions = [
    'Desliza el dedo para mover la cesta.',
    'Atrapa todas las cosas que te gustan.',
    'Pero ten mucho cuidado con las duchas. 😂',
  ];
  static const goal = 'Objetivo: 150 puntos en 45 segundos';
  static const ready = '¡ESTOY LISTA!';
  static const countdown = ['3', '2', '1', '¡YA!'];
  static const msgShower = '¡NOOOO! ¡TE HAS DUCHADO! 😂';
  static const msgSoap = '¡Cuidado, que eso hace espuma! 🫧';
  static const msgNutella = '¡DEJA UN POQUITO PARA LOS DEMÁS! 😂';
  static const msgStar = '¡EEEEESA ES MI CAMPEONA! ⭐';
  static const alertLines = [
    '🚨 ¡ATENCIÓN! ¡ATENCIÓN! 🚨',
    'SE HA DETECTADO UNA AMENAZA.',
    '¡MAMÁ HA DICHO QUE ES HORA DE DUCHARSE!',
  ];
  static const alertCount = ['3…', '2…', '1…'];
  static const showerRain = '🚿 ¡LLUVIA DE DUCHAS!';
  static const lose = [
    '¡Uyyyy! ¡Casi lo consigues!',
    'Creo que había demasiada agua por aquí. 😂',
    '¡Vamos otra vez!',
  ];
  static const loseContinue = 'SEGUIR CON LA AVENTURA';
  static const loseEasy = 'VOLVER A INTENTARLO (MODO FÁCIL)';
  static const winTitle = '🏆 ¡LO CONSEGUISTE!';
  static const win1 = [
    '¡Qué manera de atrapar Nutella!',
    'Y ni hablar de tu habilidad para esquivar las duchas… 😂',
  ];
  static const winSkipped = [
    '¡Qué manera de no rendirte!',
    'Y ni hablar de tu paciencia con las duchas… 😂',
  ];
  static const winBig = '¡Definitivamente eres Agustina!';
  static const twist = [
    '🤔 Aunque…',
    '¿Y si tu mamá ha estado practicando a escondidas?',
    '¿Y si lleva meses jugando Roblox sin que nadie lo sepa?',
  ];
  static const twistBig = '¡NO PODEMOS CORRER ESE RIESGO! 🚨';
  static const twistEnd = [
    'Tendremos que comprobar tu identidad de otra manera.',
  ];
  static const again = '🙄 ¿OTRA VEZ?';
  static const locateGift = '🎁 LOCALIZAR MI REGALO';
  static const pause = 'PAUSA';
  static const resume = 'SEGUIR JUGANDO';

  // ---------------- Dinámica 5 ----------------
  static const radar = [
    '📡 Conectando con el Polo Norte…',
    '📞 Consultando con Santa…',
    '🛰️ Buscando tu regalo…',
  ];
  static const located = '📍 ¡REGALO LOCALIZADO!';
  static const clueIntro = [
    '¡Vaya! Está mucho más cerca de lo que imaginas. 👀',
    'Santa ha dejado tu regalo en manos de una persona de muchísima confianza.',
    'Te daré algunas pistas…',
  ];
  static const clues = [
    'Es una persona muy inteligente… 🧠',
    'Muy divertida… 😂',
    'Muy, pero MUY guapa… 😎',
    'Bueno… al menos eso decía una prueba que hiciste hace un rato. 🤭',
  ];
  static const guessMom = '👩 MI MAMÁ';
  static const guessOsmany = '😎 OSMANY';
  static const guessMomWrong =
      'Mmm… casi, pero mamá no fue. 😂 Prueba otra vez.';
  static const emotional = [
    '¡Pero antes de terminar, tengo que confesarte algo!',
    'Esa persona ha preparado todo este juego especialmente para ti.',
    'Porque le encanta verte sonreír y porque eres alguien muy, muy especial para él. ❤️',
  ];
  static const ending1 = [
    'Ahora deja de mirar la pantalla…',
    'Mira a Osmany…',
    'Y pregúntale:',
  ];
  static const endingQuestion = '¿Qué estás escondiendo? 👀';
  static const endingGift = '¿Cuál es mi regalo? 🎁';
  static const merryChristmas = '🎄 ¡FELIZ NAVIDAD, AGUSTINA! 🎄';

  static const exitHint = 'Pulsa atrás otra vez para salir';
}
