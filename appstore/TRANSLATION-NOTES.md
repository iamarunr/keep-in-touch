# Notes for native reviewers

Every translation was written by Claude and has not been read by a native speaker. In Xcode each one is marked "needs review". These are the places each translator flagged.


## German (de)

- "I got in touch" ist als „Ich hatte Kontakt“ übersetzt, weil es Anruf, Nachricht und Besuch abdeckt und kurz genug für Tasten, Widget und Watch ist. Wärmer, aber länger und enger (passt nicht zu einem Besuch) wäre „Ich habe mich gemeldet“. Bitte prüfen, ob „Kontakt“ warm genug klingt.
- Für das, was man vorhat (nicht für das Eintragen), steht „sich melden“: „Sagt dir, bei wem du dich heute melden kannst.“, Siri-Satz „Bei wem soll ich mich in Been a While melden“, Screenshot-Zeile „Ein Tippen, und du meldest dich“. Das ist bewusst gemischt.
- "comes up" = „an der Reihe sein“ (Feldname „An der Reihe“, Abschnitt „Demnächst“ für "Coming up"). Alternative: „erscheint“ oder „ist dran“.
- "pace" = „Rhythmus“; das alleinstehende "How often" = „Wie oft“. "Groups and how often" heißt „Gruppen und Rhythmus“, "Changing how often" heißt „Rhythmus ändern“, weil „Gruppen und wie oft“ im Deutschen nicht als Titel funktioniert.
- Gruppennamen „Enge Freunde“ und „Kollegen“ stehen im generischen Maskulinum. Apple schreibt in neueren Systemen teils „Freund:innen“. Bitte entscheiden; neutral wäre für die dritte Gruppe auch „Arbeit“.
- "Other" ist ein einziger Schlüssel für die vierte Gruppe und für die Kontaktart im Verlauf. „Andere“ passt für die Gruppe; als Kontaktart wäre „Anderes“ oder „Sonstiges“ besser. Falls möglich, im Code zwei Schlüssel daraus machen.
- "Call" und "Message" sind je ein Schlüssel für die Taste und für die Kontaktart im Verlauf. Gewählt sind die Substantive „Anruf“ und „Nachricht“ (Apples Kontaktkarte sagt „Anrufen“).
- In warmen Sätzen (Einführung, App Store) steht „Menschen“ statt „Personen“: „Wähle die Menschen, denen du nah bleiben möchtest“. In der Bedienung und bei Zahlen bleibt es „Personen“.
- "Search %@": Ich weiß nicht, was %@ enthält. „%@ durchsuchen“ passt für ein Substantiv wie „Personen“ oder einen Gruppennamen. Bitte am Gerät prüfen.
- "Back on %@" = „Wieder am %@“, "Next list on %@" = „Nächste Liste am %@“, "Your next list is on %@" = „Deine nächste Liste kommt am %@“: passt für Wochentag („am Freitag“) und Datum („am 16. Dezember“), aber nicht, falls dort je „morgen“ oder „heute“ eingesetzt wird.
- "Birthday in %@" = „Geburtstag im %@“ setzt einen Monatsnamen voraus („im März“).
- Die Beispiele für die Ländervorwahl sind an den deutschen Sprachraum angepasst (49 Deutschland, 43 Österreich, 41 Schweiz statt USA, Großbritannien, Indien). Bei Bedarf zurückändern.
- Widget: „Heute in Kontakt · Widerrufen“ ist rund 40 % länger als das Englische. Kürzer wäre „Kontakt heute · Widerrufen“. Bitte im kleinen Widget prüfen. Ebenso „iCloud-Synchronisierung“ und die Statuszeilen mit „Synchronisierung“ (kürzer: „Sync“).
- "Save" = „Sichern“, "Undo" = „Widerrufen“, "Continue" = „Fortfahren“, "notifications" = „Mitteilungen“ nach Apples deutscher Terminologie. Der Name der App „Kontakte“ steht in Anführungszeichen, wie bei Apple. Ausnahme: Siri antwortet mit „Eingetragen.“ statt „Gesichert.“, passend zum Siri-Satz „Kontakt in … eintragen“.
- Die Formen "one" von "Every %lld days/weeks/months/years" sind gleich der Form "other" („Alle %lld Tage“), weil der Code für 1 die eigenen Einträge „Jeden Tag“ usw. nimmt und %lld in jeder Form stehen muss.
- "Time" ist als „Uhrzeit“ übersetzt (Annahme: Uhrzeit der täglichen Erinnerung). "Birthday day" und "Birthday month" als „Geburtstag: Tag“ und „Geburtstag: Monat“.
- App Store: Untertitel „Nah bleiben, nach und nach“ (Alternative: „Nah bleiben, ein paar pro Tag“). "No streaks, no scores, no red badges" = „Keine Serien, keine Punktestände, keine roten Zähler“; „Serien“ folgt Apple Fitness, „Zähler“ steht für die roten Zahlen am App-Symbol (Apples Begriff „Kennzeichen“ kennt kaum jemand). "Never a backlog" = „Nichts staut sich an“. "Mark someone as done" = „Trag einen Kontakt ein“, um „erledigt“ zu vermeiden.
- Die Datei strings-en.json enthält fünf Siri-Sätze, nicht drei. Alle fünf sind übersetzt. "Save a contact in …" ist als „Kontakt in … eintragen“ übersetzt (gemeint ist das Eintragen eines Kontakts, nicht das Sichern einer Kontaktkarte).
- Changed afterwards: "Call" is now "Anrufen".

## Spanish (es)

- "I got in touch" = "Me puse en contacto". Chosen because it covers a call, a message or a visit and works with tú alone (no vosotros/ustedes forms). It is 19 characters against 14 in English, so check it fits on the widget and Watch buttons. A warmer but narrower option would be "Ya hablamos". Spain would often say "Me he puesto en contacto"; the preterite was kept as the neutral form.
- The whole "in touch" family uses "contacto" ("Último contacto", "En contacto hoy", "De nuevo en contacto"). The same word also means an address-book contact ("1 contacto", "Contactos"). In context it reads clearly, but a reviewer should look at the screens where both meanings sit close together (add flow, person screen).
- Regional choices follow Apple's Spanish (Spain) iOS terms because the code is es: "Ajustes" (es-419 iOS says "Configuración"), "Añadir" (es-419: "Agregar"), "OK" for Done (es-419: "Listo"), "esfera del reloj" for watch face (es-419: "carátula"). "Toca" was used for tap rather than Apple Spain's "Pulsa" because it is understood everywhere. If Latin America matters, consider a separate es-419 file with those few terms swapped.
- Group names: "Colegas" is correct for colleagues everywhere, but in Spain it also means mates in casual speech. Alternatives: "Trabajo" or "Compañeros de trabajo" (long). "Amigos cercanos" is neutral; Spain might prefer "Amigos íntimos".
- "Other" is one key used as a group name, so it is plural "Otros". If the same key is ever shown as a way of contacting (the list Message, WhatsApp, Call, Email, In person, Other), it should be singular "Otro" and would need its own key.
- "Call" is "Llamada" (noun) rather than Apple's button verb "Llamar", so that Mensaje / Llamada / WhatsApp / Correo read as one set and the word also works if it is shown as a past entry.
- Gender: Spanish adjectives would have to agree with the person, so these were worded to avoid it. "Just added" = "Sin fecha aún" (no date yet): this says what the label means in the app (no last date is known) instead of "Recién añadido/a", and stays short for widgets and the Watch; the literal, longer option is "Se añadió hace poco". "Chosen" = "En tu selección" (not "Elegido/a"). "How you met" = "Cómo nos conocimos" (avoids os conocisteis / se conocieron).
- "Added %@." is "Ahora hay %@ más." and the second sentence is "Ya en la lista, sin cambios: %@." so that both "1 persona" and "3 personas" fit without a verb that changes with the number.
- Share text: "En %@ estuve en contacto con %@, …". The month is moved inside the sentence because Spanish month names are lower case ("noviembre"), which looked wrong at the start of the sentence. For the developer: month titles from the system formatter will show as "noviembre" in the Look back screen title and rows; capitalise the first letter in code if that looks wrong.
- "Back on %@", "Next list on %@" and "Your next list is on %@" use "el %@" ("Vuelve el 16 de diciembre", "Próxima lista el viernes"). This is right for a weekday or a date; it would be wrong if the code ever passed "mañana" or "hoy" there.
- The eight "about …" entries are worded to follow "en": "en una semana más o menos", "en unos 3 meses".
- Country code examples were localised: "1 para Estados Unidos, 34 para España, 52 para México" instead of US, UK and India. Change back if the original examples must stay.
- "Remind me this evening" = "Recordármelo esta tarde". If the reminder fires after about 20:00, "esta noche" is better.
- "Remove" is "Quitar" (the person leaves the app but stays in Contacts) and "delete" is "eliminar". Apple often uses "Eliminar" for both; "Quitar" was kept to make the difference clear.
- "Choose your people" is "Elige a tu gente" (warm, idiomatic) although the tab is "Personas". Elsewhere "your people" in a list of data is "tus personas".
- Names of buttons and screens inside help sentences are in curly quotes (“Me puse en contacto”, “Hoy”, “Editar”), as Apple does in Spanish, because the English relies on capital letters alone and that reads oddly in Spanish.
- "Look back" = "Mirar atrás"; "Up to date" = "Al día"; "No one today" = "Nadie por hoy"; "That's everyone for today" = "Eso es todo por hoy" (idiomatic, drops the literal "everyone").
- Siri phrases keep the English app name inside a Spanish sentence. Check on a device that Siri in Spanish recognises "Been a While" when spoken; an app name synonym may be needed. "Save a contact" is "Anota un contacto" to avoid sounding like saving an address-book contact.
- App Store: name is "Been a While: En contacto" (25 of 30; "sigue en contacto" does not fit). Subtitle "Sigue cerca, unos pocos al día" is exactly 30 and says "a few a day" rather than "a few at a time". "Red badges" is "globos rojos en el icono" (Apple's word for badges is "globos"). Keywords avoid the words used in the name and subtitle.
- Changed afterwards: "Call" is now "Llamar".

## French (fr)

- "in touch" family is built on "contact": button "J'ai pris contact", label "Dernier contact", status "Contact pris aujourd'hui", "Contact repris avec N personnes". It is neutral about the means (call, message, visit) and short enough for buttons. A warmer alternative a reviewer may prefer is "J'ai pris des nouvelles" / "Dernières nouvelles", but it is about 60% longer than the English on the main button and reads oddly after a visit.
- "In touch today · Undo" (widget row) is shortened to "Contact pris · Annuler": "aujourd'hui" is dropped to stay within the widget's width; the widget is already today's list. Restore it ("Contact pris aujourd'hui · Annuler") if there is room.
- "Undo" and "Cancel" are both "Annuler", as in Apple's French. Check the screens where both could show at once.
- "Remove" is "Retirer" (not Apple's more common "Supprimer") so that "Retirer une personne supprime ses notes" keeps the remove/delete difference, and because the person stays in Contacts.
- "Done" is "OK", Apple's French for the standard Done button. If the key is used as a heading or status rather than a button, use "Terminé".
- "On" / "Off" are "Activée" / "Désactivée", feminine to agree with "Synchronisation iCloud", the only place they are shown. If they are reused for another label, check the gender (Apple's neutral alternative is "Oui" / "Non").
- "Chosen" is "Choisi" (masculine by default) and "Just added" is "Ajout récent" (a noun, to avoid gender agreement with the person). Check "Choisi" where it is shown.
- "Other" is translated as the group name, "Autres" (plural). If the same key is also shown as a way of getting in touch (after Message, Call, Email), that use would want "Autre".
- "Call" is "Appel" and "Message" is "Message" (nouns, like the buttons on Apple's contact card in French). If "Call" is only ever a verb button, "Appeler" also works.
- "Search %@": the code line shown did not say what %@ holds. "Rechercher parmi %@" assumes a count such as "12 personnes". If it holds a group name, use "Rechercher dans %@".
- Dates after a colon: "Back on %@", "Next list on %@" and "Your next list is on %@" use "Retour : %@", "Prochaine liste : %@", "Votre prochaine liste : %@" because French needs no article before a weekday ("vendredi") but needs "le" before a date ("le 16 décembre"); the colon fits both.
- "Added %@." is "Ajout de %@." and "left as they are" is "sans changement" so that "1 personne" and "3 personnes" both fit without agreement.
- "back in touch after 6 months or more" (caption under a number) is "contact repris après 6 mois ou plus", invariable so it fits 1 and several.
- "Choose your people" is "Choisissez vos proches" ("vos personnes" is not French). Everywhere else "people" is "personnes".
- Country code examples were adapted for France: "33 pour la France, 44 pour le Royaume-Uni, 1 pour les États-Unis" instead of US, UK, India.
- Names of buttons and screens quoted inside sentences are in « » with non-breaking spaces (« J'ai pris contact », « Modifier », « Groupes et rythmes »). All spaces before : ? and inside « » are U+00A0. Apostrophes are straight, as in the English.
- "I got in touch with ${person}" is "J'ai pris contact avec ${person}": "avec" needs no elision before a name starting with a vowel.
- Siri phrases use the informal imperative ("Ouvre…", "Note…"), which is how people speak to Siri in French, while the app itself uses "vous". "Save a contact" is "Note un contact", meaning a moment of contact, not an address-book entry.
- App Store: name "Been a While : garder le lien" (29 of 30), subtitle "Quelques proches à la fois" (drops "stay" to fit 30). shot2 "Un geste pour prendre des nouvelles" is 35 of 36 and uses the warmer "prendre des nouvelles" on purpose. "PRIVATE BY DESIGN" is "CONÇUE POUR RESTER PRIVÉE"; "Never a backlog" is "Rien ne s'accumule".
- "Look back" is "Rétrospective"; "How you met" is "Votre rencontre"; "Open at login" is "Ouvrir avec la session" (macOS wording).

## Italian (it)

- Core verb: 'in touch' is rendered with 'sentirsi / sentire qualcuno' (the everyday Italian for being in touch by call or message; it stretches to a visit). The button 'I got in touch' is 'Ci siamo sentiti' (literally 'we were in touch'): first person plural, because every first-person-singular option needs the gender of the user or of the person ('L'ho sentito/a', 'Mi sono fatto/a vivo/a'). 'Sentiti' is the generic masculine plural; two women would strictly say 'sentite'. Please confirm this is acceptable.
- As a noun, 'in touch' is 'contatto': 'Ultimo contatto 5 mesi fa', 'Di nuovo in contatto con 3 persone'. 'In touch today' is 'Sentiti oggi' (short for 'Ci siamo sentiti oggi'), chosen for the widget's width; 'Ultimo contatto oggi' would be the more regular alternative if there is room.
- 'Later' is 'Più avanti' (later on, in the coming days) rather than Apple's 'Più tardi', which suggests later the same day. It is 10 characters against 5; if it does not fit on the Watch, 'Dopo' is the short fallback.
- 'pace' is 'ritmo' ('Ogni gruppo ha il suo ritmo', 'Gruppi e ritmi', 'Cambiare il ritmo'); the label and question 'How often' is 'Ogni quanto', also used inside sentences ('ogni quanto compare'). 'comes up' is 'compare', 'Coming up' is 'In arrivo'.
- 'list' is 'lista' (warmer, everyday) rather than Apple's more formal 'elenco'.
- Group 'Other' is 'Altri' (other people). The same English key 'Other' also appears in the code's list of channels (Message, Call, In person, Other); if that key is ever shown as a channel it should read 'Altro', so it would need its own key.
- 'Chosen' is 'Scelto' (masculine singular, agreeing with 'contatto'). I could not tell from the code line whether it labels one row or heads a section of several people; if it heads a list it should be 'Scelte'.
- 'Just added' is 'Aggiunta recente' (a noun phrase, 'recent addition') to avoid a gendered participle under a person's name ('Appena aggiunto/a').
- Dates: 'Back on %@' is 'Torna il %@', which assumes %@ is a day and month ('17 dicembre'). If it can be a weekday or 'domani', change to 'Torna %@'. 'Next list on %@' and 'Your next list is on %@' take either a weekday or a date, which need different grammar in Italian ('venerdì' but 'il 16 dicembre'), so they use a colon: 'Prossima lista: %@', 'La tua prossima lista: %@'.
- 'Birthday in %@' is 'Compleanno in %@' ('in marzo', 'in aprile'), which works before every month name without the a/ad problem.
- Count sentences are worded so '1 persona' and '3 persone' both fit: 'Hai aggiunto %@.', 'Chi c'era già resta com'è: %@.', 'di cui %lld dopo 6 mesi o più', 'di nuovo in contatto dopo 6 mesi o più'. The share text is in the first person ('ho sentito 12 persone').
- Country code examples were adapted for Italian readers: '39 per l'Italia, 44 per il Regno Unito, 1 per gli Stati Uniti' (India dropped). Revert if the examples must match the English.
- On/Off are 'Sì/No', as in iOS Settings in Italian. 'Time' is 'Ora' (time of day, as in Reminders); 'Search %@' is 'Cerca %@' without knowing what %@ holds.
- Siri phrases: 'I got in touch in …' is 'Ho sentito qualcuno in …' (natural to say aloud); 'Save a contact in …' is 'Segna un contatto in …' ('log a contact'), which, like the English, could be heard as saving an address-book contact.
- Store name: 'Been a While: Sentiamoci' ('let's be in touch', the idiomatic Italian sign-off and the app's own verb). The literal 'resta in contatto' is one character over the limit; 'Been a While: In contatto' is the plainer alternative. The subtitle is exactly 30 characters.
- Store: 'PRIVATE BY DESIGN' is 'PENSATA PER LA PRIVACY'; 'streaks' is 'serie da mantenere'; 'Mark someone as done' is 'Segna che vi siete sentiti'; screenshot 2 uses the idiom 'farti sentire' (to reach out).
- Changed afterwards: "Search %@" is now "Cerca tra %@".

## Portuguese (Brazil) (pt-BR)

- Capitalisation: the app's own labels and buttons are in sentence case, as in the English ("Entrei em contato", "Amigos próximos"). Apple's pt-BR apps use title case for buttons and titles ("Adicionar Pessoa"). Apple's own names are kept as Apple writes them (Ajustes, Contatos, Tela de Início, Tela Bloqueada, Atalhos). Decide whether you want Apple-style title case throughout.
- "ring" is "círculo", the word Apple uses in pt-BR for the Activity rings. "anel" is the literal alternative.
- "Done" is "OK", Apple's pt-BR for the standard Done button. If this key is also shown as a status label (people already done today), "Concluído" would fit better there.
- "Call" is "Ligar" (as on Apple's contact card). The same key is also a channel name in a person's history, where the noun "Ligação" would read better. One key, two uses.
- "Other" is "Outros" for the group. The same key is also the last channel in the list Message / WhatsApp / Call / Email / In person / Other, where singular "Outro" would be more exact.
- "On" / "Off" are "Ativada" / "Desativada", feminine to agree with "Sincronização do iCloud", the only place the code lines show them. If they are used next to a masculine label, they need "Ativado" / "Desativado".
- "Chosen" is "Escolhido" (masculine singular, agreeing with "contato" in the contact list). If it is a heading over several people it should be "Escolhidas".
- "Added %@." is worded "A restauração adicionou %@." so that "1 pessoa" / "3 pessoas" fits without gender or number agreement. This assumes the message only appears after restoring a backup.
- "Search %@" is "Buscar em %@". I could not tell from the code line what %@ holds (a count of people or a group name); "em" works for both.
- Dates and weekdays: "Back on %@", "Next list on %@" and "Your next list is on %@" use a colon ("Volta: %@", "Próxima lista: %@", "Sua próxima lista: %@") because Portuguese needs a different preposition for a weekday (na sexta-feira, no sábado) and for a date (em 16 de dezembro).
- "%lld days ago" and the like start with a capital ("Há 5 dias") because they stand alone in the same place as "Hoje" and "Ontem".
- "Just added" is "Acabou de entrar" to avoid a gendered form (adicionado/adicionada). "Up to date" is "Tudo em dia". "That's everyone for today" is the idiom "Por hoje é só". "Look back" is "Retrospectiva". "Coming up" is "Em breve".
- "iCloud sync" ("Sincronização do iCloud") is about twice the English length; check that the Settings row does not truncate.
- Country code help text keeps the English examples (US, UK, India). For Brazilian users an example with 55 for Brazil would be more useful, but that changes the content, so I left it.
- Store: "streaks" is "sequências de dias" and "red badges" is "bolinhas vermelhas" (the everyday word; Apple's formal term is "emblemas"). "PRIVATE BY DESIGN" is "FEITO PARA SER PRIVADO" and "EVERYWHERE YOU LOOK" is "PARA ONDE VOCÊ OLHAR".
- Store keywords avoid "contato" because it is in the name. "contatos" (plural) may be worth adding if the store treats it as a separate word; there are a few characters to spare.
- Siri phrase "Save a contact in …" is "Registrar um contato no …" (log a contact made), not "Salvar um contato", which would sound like saving an address-book entry.

## Japanese (ja)

- 「I got in touch」は「連絡した」に統一しました。電話やメッセージには自然ですが、直接会った場合には少し合わないと感じる人もいるかもしれません。代案は「連絡をとった」「話した・会った」です。
- 「People」(タブ名) は Apple の“写真”にならって「ピープル」にしました。数えるときや文中では「人」「%lld人」を使っています。より温かい代案は「みんな」「大切な人」です。
- 「comes up」は「表示される」に統一しました。ラベルの「Comes up」は値 (例: 2か月ごと) の前に置かれるため「リストに表示」としています。「Coming up」は「これから」です。
- 「pace」と「how often」はどちらも「ペース」に統一しました (「グループとペース」「ペースを変える」)。
- 「Colleagues」は「同僚」ではなく、上司や取引先、元同僚も含めやすい「仕事仲間」にしました。「Close friends」は「親しい友達」です。
- 「about …」の8件は「約2か月後」のように「後」まで含め、「次のリマインダーは%@です。」にそのまま入る形にしています。
- 「Back on %@」は %@ が「明日」・曜日・日付のどれでも助詞が合うように「次の表示: %@」としました。「Next list on %@」「Your next list is on %@」も同じ理由で助詞「に」を使っていません。
- 「Search %@」は %@ の中身がコードの行から判断できませんでした。「%@を検索」としています (例: 「245件の連絡先を検索」)。
- 「Who」(手入力フォームのセクション見出し) と「Person」(Siri/ショートカットのパラメータ名) はどちらも「相手」にしました。「When」は「いつ」です。
- 「Call」と「Phone」はどちらも「電話」です (iOSの連絡先カードのボタンにならいました)。「More」と「Other」はどちらも「その他」です。
- 「Never」は「前回の同期」の値としてのみ使われる前提で「なし」にしました。
- 国番号の説明は英語どおり米国・英国・インドの例のままです。日本のユーザー向けに「日本は81」を加えるかどうかは検討してください (英語にない情報なので追加していません)。
- Siriのフレーズ: 「Save a contact in …」の contact は連絡先ではなく「連絡したこと」の意味と解釈し、「${applicationName}に連絡したことを保存」としました。英語のアプリ名を日本語の文中で声に出すことになるため、実機のSiriで認識を確認してください。
- 「1 person today: %@.」「%lld people today: %@.」は「今日は2人、田中太郎、鈴木花子です。」のようになります。名前に敬称は付きません。
- 記号はAppleの日本語UIにならい、句読点は全角 (。、)、疑問符・コロン・かっこは半角 (? : ( )) にし、画面上の名称は “ ” で囲んでいます。「サーバ」は長音なし、「アプリ」は現行のiOSの表記に合わせました。
- App Store: 説明文の見出しは日本語に大文字がないため、そのままの1行にしています。名前は「Been a While: 大切な人とつながる」、サブタイトルは「数人ずつ、ずっと親しいままで」です。キーワードには日本語で実際に検索されそうな「久しぶり」「ご無沙汰」「近況」を入れました。

## Korean (ko)

- Register: the app's own text is written in 해요체 throughout, as BRIEF.md asks (statements end in -어요/-돼요, instructions in -하세요, questions in -하셨나요?). Apple's system text more often uses 합니다체 for statements; if the reviewer prefers that, it is a mechanical change. Buttons, row labels and status titles are noun-style (추가, 그룹 선택, 동기화 꺼짐).
- "I got in touch" = 연락했어요 (first person, past). 연락 covers calls and messages naturally; for a visit Korean would more often say 만났어요, but one term was required. A noun-style alternative is 연락 완료.
- "reminder" = 알림, which is also Apple's word for "notification". 미리 알림 was avoided because it is the name of Apple's Reminders app, and 리마인더 is a loanword Apple does not use. Check the sentence "Notifications are turned off..." still reads clearly next to "매일 알림".
- "comes up" = 올라오다 (오늘 목록에 올라와요). The label "Comes up" (followed by e.g. 2개월마다) became 올라오는 주기, and "Coming up" became 올라올 예정; a reviewer may prefer 예정 alone or 곧 올라와요.
- "pace / how often" = 연락 주기 (주기 for short). "ring" = 링, as in Apple's Activity rings.
- "People" (tab and list title) = 사람들; in compounds it is 사람 (사람 추가, 사람 선택). "Everyone" in the People picker = 전체.
- "Call" (button) and "Phone" (field label) are both 전화. Apple's Contacts card labels the call button 통화; change Call to 통화 if the two need to differ.
- Counts use N명 ("1 person" = 1명), so particles after a count are always the consonant forms: %@을, %@은, %@과 in "Added %@.", "Added %@. %@ already here..." and the Look back share text. If "1명" is ever changed to a form not ending in 명, those three need rewording.
- "Back on %@" = %@에 다시 올라와요 and "Your next list is on %@" = 다음 목록은 %@에 준비돼요: correct for weekdays and dates (금요일에, 12월 16일에). If the date helper can return 내일 or 오늘 here, 내일에 would read slightly off.
- "Last in touch yesterday" = 마지막 연락 어제, kept parallel with 마지막 연락 5개월 전. It is telegraphic; 어제 연락함 is the more natural alternative if parallelism does not matter.
- "Birthday in %@" = %@ 생일, assuming %@ is a localized month name such as 3월.
- "Search %@": the code line given did not show what %@ holds; translated as %@ 검색.
- "That's everyone for today" = 오늘은 여기까지예요 ("that's it for today"), chosen over a literal 오늘은 모두 연락했어요 because some people may have been moved with Later.
- "by hand" = 직접 (직접 추가, 직접 입력). "Add people by hand" / "Add someone by hand" / "Add by hand" are deliberately close to each other.
- Siri phrases are in the casual spoken command style Korean Siri phrases normally use (…해 줘, …누가 있어). "Save a contact in …" was read as saving a record of having been in touch (연락 기록 저장해 줘), not saving an address-book contact.
- "Used for phone numbers saved without a country code. Digits only: 1 for the US..." keeps the English examples (US, UK, India); Korea's 82 is not mentioned because the English does not have it.
- UI names quoted inside sentences use ‘ ’ (‘연락했어요’, ‘편집’, ‘오늘’), as Apple's Korean text does, even where the English has no quotation marks.
- App Store: Korean has no capitals, so section headings are plain lines (사용 방법, 링, 어디서나 한눈에, 처음부터 비공개로 설계, 부담을 주지 않는 앱). "A GENTLE APP" was rendered as 부담을 주지 않는 앱 ("an app that puts no pressure on you"); 다정한 앱 is the closer literal option. "watch face" = 시계 페이스 (Apple's term).
- App Store keywords avoid the words in the name and subtitle (연락, 지내기, 사람, 가깝게); 주소록 is used instead of 연락처 for that reason. The store name phrase is 연락하고 지내기; 안부 전하기 is a warmer alternative.
- "On this iPhone / iPad / Mac" = 이 iPhone에 저장됨 etc., read as the status title saying where the list is kept. If it is used as a plain location label, 이 iPhone alone is enough.
- "Birthday month" / "Birthday day" (picker labels) = 생일(월) / 생일(일).

## Chinese (Simplified) (zh-Hans)

- People (tab and list name) is 所有人, and the Everyone/Groups switch is 全部/分组. 联系人 was avoided on purpose because Apple uses it for address-book contacts (the Contacts app is 通讯录), and the English keeps People and Contacts apart. Alternatives a reviewer might prefer for the tab: 名单 or 亲友.
- Because 人 does not combine well with verbs, 'Add people', 'Add person' are just 添加, and 'Add by hand', 'Add people by hand', 'Add someone by hand' and the title 'New person' are all 手动添加. 'Choose people' (the title of the contacts chooser) is 选取联系人, since at that point they are address-book contacts.
- Later is 改天 ('another day') rather than Apple's usual 稍后, which suggests 'in a little while'; the button means a week. Check it reads well as a button and as the Help heading.
- Close friends is 密友 (two characters, matching 家人/同事/其他). 好朋友 is a warmer, plainer alternative.
- 'list' is 名单 (a list of people) everywhere, not 列表.
- pace / how often is 节奏 everywhere (分组与节奏, 更改节奏, section header 节奏). The row label 'Comes up' is 出现, shown beside a value such as 每 2 个月; a reviewer may prefer 出现频率 there.
- 'Last in touch 5 months ago' is written as a label plus value: 上次联系：5 个月前. 'Back in touch with N people' is 重新联系了 N 人.
- The 'about ...' entries are 约 1 周 / 约 %lld 个月 and the four sentences put the placeholder first: %@后再提醒 (for example 约 2 个月后再提醒。).
- 'Search %@': the source line does not show what %@ holds. It is 搜索%@ with no space, which is right if the value is Chinese text; add a space if it turns out to start with a Latin word or a digit.
- 'Birthday in %@' is %@过生日 so it reads correctly whether the month arrives as 三月 or 3月. Date placeholders ('Back on %@', 'Next list on %@', 'Your next list is on %@') are also placed first for the same reason.
- Buttons: Message 信息, Call 通话, Email 邮件 (the field labels use 电子邮件 and 电话). Check 通话 against the current iOS contact card wording (older versions used 呼叫).
- On / Off are 打开 / 关闭 as values of the iCloud sync row; 'Close' the button is also 关闭.
- 'Country code' is 国际区号, the everyday term, rather than Apple's longer 国家或地区代码. The examples (US 1, UK 44, India 91) are kept as in English; mainland China's 86 is not mentioned.
- 'Who' (section header above the name fields) is 是谁, 'When' is 时间, and the Siri parameter title 'Person' is 联系的人. All three are single English words with little context; please check them on screen.
- 'No one today' is 今天没有人 on widgets, Watch and menu bar to stay short; the spoken Siri answer is the fuller 今天没有要联系的人。
- Siri phrases: there are five in the file, not three. 'Save a contact in ...' is taken to mean logging that you were in touch (记一次联系), not saving an address-book contact.
- Share is 共享 (Apple's zh-Hans system term) for both contact access and 'Share the numbers'; 分享 is the more colloquial word if the reviewer prefers it for the latter.
- App Store: the name uses a full-width colon (Been a While：保持联系). The description's 'a cousin' is 表亲; 'No streaks' is 没有连续打卡; 'red badges' is 红色角标. Keywords were chosen for search, not translated word for word.
- Changed afterwards: "Search %@" is now "搜索 %@".

## Hindi (hi)

- "I got in touch" is rendered as बात हो गई ("we've talked / it's done") and the whole 'in touch' family uses बात (आज बात हुई, 5 महीने पहले बात हुई, बात कब हुई?). Chosen over the literal मैंने संपर्क किया because संपर्क is also Apple's word for Contacts and the two collided on many screens, and because बात हो गई is what a friend would say. It has no explicit 'I' and is slightly talk-flavoured for a visit or a one-way message; a reviewer who prefers the literal form should change the whole family together.
- "comes up" is rendered with बारी आना ("their turn comes"), which keeps the verb agreeing with बारी and so avoids the person's gender. "Coming up" (section title on Today) is आने वाले दिनों में, not a बारी phrase.
- "pace" and the label "How often" are both अंतराल (समूह और अंतराल, अंतराल बदलना); inside sentences 'how often' is कितने समय में. अंतराल is a little formal; check it feels plain enough.
- "ring" is रिंग, treated as feminine (रिंग भरी होती है). Check against how Apple's Hindi Fitness app genders रिंग.
- Apple terms written from memory, not looked up: Undo = पूर्ववत् करें, Done = पूर्ण, Back = पीछे, Quit (Mac menu) = छोड़ें, Yesterday = बीता कल (used only for the standalone label, because bare कल also means tomorrow), Up to date = अप-टू-डेट, Restore = रीस्टोर करें, Analytics = ऐनालिटिक्स. Please verify against Hindi iOS and macOS.
- "Search %@": the code line for this key was not in the file, so I could not tell what %@ holds. Translated as "%@ खोजें", which works for a count of contacts or a group name in plain form.
- "Save a contact in ${applicationName}" (Siri phrase) is read as 'log that I was in touch', not 'save an address-book contact': ${applicationName} में बातचीत दर्ज करो. Siri phrases use the तुम imperative (खोलो, दर्ज करो), as Hindi Siri examples do. "Who should I get in touch with" adds आज (today) to sound natural when spoken.
- "by hand" is ख़ुद लिखकर ('by typing it yourself'), since हाथ से reads oddly in Hindi.
- To avoid gender agreement with the user, 'you can …' is written as चाहें तो … (imperative) or as a passive (बदला जा सकता है) instead of आप … सकते हैं. "Just added" is अभी जोड़ा है and "Chosen" is चयनित for the same reason (the person's gender).
- Counts of people: 1 व्यक्ति / N लोग. Hindi's 'one' plural category also covers 0, so the 'one' forms use व्यक्ति (0 व्यक्ति). Sentences that take a people count in %@ are worded with a colon (जोड़े गए: %@।) so the plain form fits without a postposition.
- Share text ("%@: in touch with %@ …") begins "%@ में जिनसे बात हुई:", which assumes the first %@ is a month and year such as नवंबर 2026.
- Time units use everyday words (हफ़्ते, साल, महीने) rather than सप्ताह / वर्ष. The 'about …' entries are in the oblique form so they fit before में (लगभग 1 हफ़्ते में).
- Group and screen names inside sentences are set in “ ” because Devanagari has no capitals to mark them. Store section headings are plain lines for the same reason.
- Store keywords mix Devanagari and English search words (friends, family, reminder, birthday; 'personal crm' and 'network' were dropped to fit 100 characters), since many Hindi-speaking users search the App Store in English. Store subtitle is 'क़रीब रहें, थोड़े-थोड़े करके' (little by little) to fit 30 characters.
