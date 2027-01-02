[English](README.md) · [Français](README.fr.md) · **Deutsch**

![Murgold-Banner mit dem Maskottchen, einem Murloc-Bauern mit Strohhut](.github/readme/banner.png)

Hat sich dein letzter Besuch in Zul'Farrak gelohnt, oder hast du 50 Minuten lang nur für Reparaturen gearbeitet? Murgold zeichnet deine Farms in World of Warcraft: Forever auf und sagt dir, was sie eingebracht haben, zu Preisen des Auktionshauses und beim Händler. Außerdem verfolgt es dein Gold vom Login bis zum Logout. So siehst du, woher es kommt und wohin es geht.

Das ist eine frühe Version, im Spiel getestet. Das Addon ist auf Englisch, Französisch und Deutsch: Es folgt der Sprache deines Spiels, und in jeder anderen Sprache erscheint es auf Englisch.

## Installation

Lade die ZIP-Datei der neuesten Version unter [Releases](https://github.com/bedhev-spec/Murgold/releases) herunter, schließe das Spiel und entpacke den Ordner `Murgold` nach `Interface/AddOns`. Starte Forever und klicke dann auf den Murloc an der Minimap oder gib `/murgold` ein.

Installiere auch ein Preis-Addon, wenn du Preise des Auktionshauses möchtest: [Auctionator](https://www.curseforge.com/wow/addons/auctionator), TradeSkillMaster (TSM), [Auctioneer](https://www.curseforge.com/wow/addons/auctioneer-forever) oder [Forever Profiteer](https://www.curseforge.com/wow/addons/forever-profiteer). Ohne Preis-Addon vergleicht Murgold deine Farms zu Händlerpreisen. Installierst du später eines, bleiben die vorher aufgezeichneten Farms mit ihrem Händlergold in deinen Listen, werden aber nicht mit den neuen verglichen.

Ein Preis-Addon kennt unter Umständen nur Preise, die es schon gesehen hat: Hat es noch keine, scanne das Auktionshaus, bevor du farmst. Ein Gegenstand ohne Auktionspreis zählt zum Händlerpreis, und eine Farm behält die Preise, die beim Beenden galten.

## Eine Farm aufzeichnen

1. Klicke im Fenster auf **Farm starten**, klicke mit gedrückter Umschalttaste auf den Minimap-Button oder gib `/murgold rec` ein. Der Befehl funktioniert auch in einem Makro. Allein in einem Dungeon musst du nichts tun: Die Farm startet von selbst, wenn du eintrittst.
2. Plündere wie gewohnt. Murgold notiert die Gegenstände und Münzen, die du bekommst, die geplünderten Gegner, die Bosse, die Zeit, den Ort, deine Buffs, die Verbrauchsgüter, die du benutzt, und deine Tode.
3. Klicke auf **Stop** in der Leiste oder wiederhole denselben Klick oder Befehl.

Für eine Pause klickst du auf den roten Punkt der Leiste oder gibst `/murgold pause` ein; dasselbe noch einmal setzt die Farm fort. Während einer Pause zählt nichts. Eine Dungeon-Farm geht nur in ihrem Dungeon weiter, eine Farm in der offenen Welt nur in der offenen Welt. Nur du beendest eine Pause. Betrittst du allein einen Dungeon mit einer Farm von einem anderen Ort, pausiert oder nicht, bietet Murgold an, sie zu beenden und diesen Dungeon aufzuzeichnen.

Danach zeigt ein kleines Fenster das Gold zu Preisen des Auktionshauses (ohne Preis-Addon zu Händlerpreisen), das Gold pro Stunde (ab 5 Minuten), was du gesammelt hast und was die Farm an Reparaturen gekostet hat. Die Reparaturen werden nicht abgezogen. Sobald du am selben Ort schon drei Farms von mindestens 5 Minuten hast, sagt es dir auch, ob diese besser oder schlechter als üblich war. **Zur Farm** öffnet ihre Seite.

Während du farmst, zeigt eine kleine Leiste den Ort, die Zeit, das bisherige Gold und ab 5 Minuten das Gold pro Stunde dieser Farm. Klicke auf den Namen oder die zwei Pfeile dahinter, um stattdessen deine Session zu sehen: Zeit, Gold und Gold pro Stunde aller deiner Farms seit dem Login. Noch ein Klick führt zurück; fahre mit der Maus über die Leiste, um beide Beträge pro Stunde zu sehen. Der Brustpanzer zeigt von Grün bis Rot den Zustand deines am stärksten abgenutzten Ausrüstungsteils. Der Pfeil öffnet ein Diagramm, das der Leiste folgt: das Gold dieser Farm oder das Gold pro Stunde jeder Farm der Session, mit einer weißen Linie für den Durchschnitt. Du kannst die Leiste mit der Maus verschieben.

Sonst zeigt ein Widget deine Session: Einnahmen minus Ausgaben seit dem Login und das Gold pro Stunde. Das Gold pro Stunde erscheint nach 5 Minuten. Es zählt Quests, Münzen und Verkäufe an Händler und im Auktionshaus, Zeit in der Stadt eingeschlossen, aber weder Post noch Handel. Klicke auf den Knopf mit dem roten Punkt, um eine Farm zu starten: Die Leiste der Farm nimmt bis zum Ende den Platz des Widgets ein. Fahre mit der Maus über das Widget, um die Einzelheiten zu sehen, mit dem geschätzten Gold der Farms dieser Session und der letzten Farm, und verschiebe es, indem du es an einer beliebigen Stelle ziehst.

In einem Dungeon schlägt die Leiste vor, die Farm zu beenden, wenn der Endboss tot ist oder wenn du den Dungeon lebend verlässt; beim Verlassen kannst du sie auch pausieren. Kennt Murgold den Endboss eines Dungeons nicht, fragt es nach jedem Boss, und mit **Weiter** läuft die Farm weiter.

Das Spiel lässt dich pro Stunde nur in wenige neue Dungeons. Murgold zählt sie und sagt dir, wie viele übrig sind oder in etwa wie vielen Minuten der nächste möglich ist: wenn du mit der Maus über das Widget fährst, neben dem Titel von **Dungeons** und im Ergebnis einer Dungeon-Farm, sobald zwei oder weniger übrig sind. Das ist eine Schätzung, denn das Spiel nennt die Zahl nicht. Murgold rechnet für jeden Charakter mit 5 Dungeons pro Stunde, alle zusammen, und nennt vielleicht eine etwas längere Wartezeit als nötig. In der ersten Stunde, in der es einen Charakter begleitet, können ihm Dungeons entgangen sein: Dann zeigt es 5, abzüglich der gesehenen, mit einem Warnzeichen. Danach wird vor dem ersten Dungeon der Stunde nichts angezeigt. Die Minuten haben dieses Zeichen immer. Ein Tooltip (beim Widget eine Zeile darunter) sagt, warum.

## Dein Gold verfolgen

Sessions brauchen keinen Button. Vom Login bis zum Logout zählt Murgold zusammen, was dein Charakter einnimmt und ausgibt, nach Grund: Quests, erbeutete Münzen, Händler, Auktionshaus, Reparaturen, Post, Lehrer, Flüge und Handel. Was es nicht erklären kann, steht unter „Sonstiges“.

Gib `/murgold gold` ein, um die laufende Session zu sehen. Beim nächsten Login nennt eine Zeile im Chat das Ergebnis der letzten.

**Mein Gold** zeigt den Charakter, den du spielst, heute oder über einen längeren Zeitraum: was er am Anfang hatte, was er eingenommen und ausgegeben hat und was er jetzt besitzt. Die Seite zeigt auch, woher das Gold kommt und wohin es geht, das Gold im Verlauf und unter **Beste Farms** den besten Dungeon und die beste einzelne Farm ab 15 Minuten in der offenen Welt. Für einen anderen deiner Charaktere öffnest du eine seiner Sessions: **Alle Sessions** zeigt ihn über dieselben Zeiträume. **Alle Charaktere** rechnet sie zusammen und zeigt, wem das Gold gehört: Deine vier reichsten Charaktere haben je eine Farbe, in der Liste, bei den Quellen und in beiden Diagrammen, alle anderen sind zusammengefasst.

Beide Seiten listen auf, was du **im Auktionshaus verkauft** hast, nach Gegenstand und mit dem Gold, das du nach Abzug der Gebühr bekommen hast. Ein Gegenstand, der aus keiner deiner Farms stammt, bekommt sein Bild, sobald Murgold ihn beim Öffnen des Auktionshauses in deinen Taschen gesehen hat; bis dahin hat er ein Fragezeichen. Murgold sagt nicht, aus welcher Farm ein verkaufter Gegenstand kommt, denn das Spiel verrät es nicht.

## Finden, was sich lohnt

- **Alle Farms** und **Offene Welt** listen deine Farms nach Datum, Gold oder Gold pro Stunde auf. Die Liste hat Abschnitte: die letzte Stunde, der letzte Tag, diese Woche, dann jeder Monat. Ein Klick auf einen Abschnitt klappt ihn zu, seine Summen bleiben sichtbar. **Nach Ort** macht stattdessen einen Abschnitt für jeden Ort.
- Das Suchfeld über den Listen der Farms, Dungeons und Sessions findet einen Ort, ein Datum oder einen Charakter. Du kannst mehrere Wörter eingeben, zum Beispiel `tanaris dez`. Bei den Sessions findet es auch die Orte deiner Farms.
- **Übersicht** erzählt eine Farm der Reihe nach und nennt den besten Gegenstand jedes Bosses oder seltenen Gegners. Ein Balken teilt ihr Gold in zwei Teile: Münzen, graue und weiße Gegenstände auf der einen Seite, grüne und bessere auf der anderen. **Beute** zeigt, woher das Gold stammt, dann jeden Gegenstand und wo er sich am besten verkauft. Hast du den Gegenstand in den letzten 30 Tagen verkauft, steht in seiner AH-Zeile auch, zu welchem Preis. Unter den Beträgen einer beendeten Farm zeigen kleine Bilder die Buffs, die du während mindestens 5 % der Farm hattest, die längsten zuerst, höchstens 12. Sehr kurze Buffs fehlen. Fahre mit der Maus über ein Bild, um zu sehen, wie viel Prozent der Farm du den Buff hattest. Das Spiel verbirgt deine Buffs im Kampf: Ein Buff, der im selben Kampf beginnt und endet, fehlt deshalb. Die Zeile darunter zeigt die Verbrauchsgüter, die du benutzt hast, etwa Tränke, Essen, Schriftrollen, Verbände und Dynamit, mit ihrer Anzahl und ihrem Wert im Auktionshaus. Das ist nur eine Information: Murgold zieht ihn nie von deinem Gold ab, denn selbst hergestellte kosten dich weniger. Hat keines einen AH-Preis, steht dort ein Strich. Fahre nach dem Ende der Farm mit der Maus über ein Verbrauchsgut, das einen Buff von weniger als 30 Minuten gibt, um zu sehen, wie lange du diesen Buff höchstens hattest, auch im Kampf.
- **Entzaubern**, der dritte Reiter einer Farm, zeigt für jede Waffe und Rüstung ab grüner Qualität den Preis im Auktionshaus, den Preis beim Händler und was das Entzaubern bringen könnte. **Chancen ansehen** öffnet die Einzelheiten. Entzaubern ist eine Wette und zählt deshalb nie zum Gold einer Farm. Den Reiter gibt es nur bei Farms, die mit einem Preis-Addon aufgezeichnet wurden. Es funktioniert mit jedem Preis-Addon: Die Materialien haben die Preise des Addons, das diese Farm nutzt. Bei epischen Gegenständen beginnt das ab Gegenstandsstufe 40. Ein epischer Gegenstand ab Gegenstandsstufe 56 gibt auf Forever möglicherweise keinen Kristall: Murgold zeigt den Wert, empfiehlt es aber nie. Ein goldener Punkt auf dem Reiter zeigt, dass sich das Entzaubern bei mindestens einem Gegenstand lohnen könnte. Er pulsiert nicht mehr, sobald du den Reiter geöffnet hast.
- In der offenen Welt zeigt eine Karte deinen Weg, wo du das Gold erbeutet hast, und deine besten Funde.
- **Dungeons** stellt den Dungeon mit dem meisten Gold pro Stunde an den Anfang. Solo-Farms und Farms in einer Gruppe werden getrennt gezählt, und jeder Flügel des Scharlachroten Klosters hat eine eigene Zeile. Unter der Liste vergleicht ein Diagramm die Farms des gewählten Dungeons: das Gold im Lauf der letzten zehn oder das Gold pro Stunde jeder der letzten 40, genauso geteilt. **Ausblenden** entfernt das Diagramm, dann passen doppelt so viele Dungeons auf die Seite. **Nach Datum** listet stattdessen jede Farm in einem Dungeon auf.
- Auf der Seite eines Dungeons vergleicht **Hat dich ein Buff schneller gemacht?** die übliche Dauer deiner letzten Farms dort mit und ohne einen Buff, sobald es 3 mit und 3 ohne gibt. Verbrauchsgüter mit einem kurzen Buff, etwa ein Trank für 30 Sekunden, werden auch verglichen: Farms, in denen du eines benutzt hast, mit Farms ohne. Das ist nur ein Hinweis: Auch deine Stufe und Ausrüstung ändern sich. Farms aus der Zeit, bevor Murgold Buffs notierte, bleiben außen vor.
- **Gegner** listet alle Gegner auf, die du geplündert hast, mit ihrem Gold und ab 10 Leichen auch dem Gold pro Leiche.

Klicke auf ein Diagramm im rechten Bereich, um es zu vergrößern. Klicke in der Beute einer Farm auf einen Gegenstand mit Auktionspreis, um ihn zum Händlerpreis zu zählen, und klicke noch einmal, um das rückgängig zu machen. Der Papierkorb löscht eine beendete Farm oder Session, nachdem du es bestätigt hast.

## Nach deinem Geschmack

Öffne **Optionen** im Fenster oder über **Optionen → AddOns** im Spiel. Die Optionen gelten für alle deine Charaktere. Der erste Reiter, **Allgemein**, enthält, was Murgold anzeigt, der Reiter **Farms**, was es mit einer Farm macht. Der Reiter **Neuerungen** listet auf, was jede Version gebracht hat.

- Wähle ein Design: **Murgold**, flach und dunkel, oder **Forever**, wie die Fenster des Spiels. Klicke danach außerhalb des Kampfes auf **Neu laden**.
- **Minimap-Button anzeigen** zeigt oder versteckt diesen Button. `/murgold` funktioniert auch ohne ihn.
- **Ein Bild über Kräutern und Erzen zeigen** zeigt ein Bild über dem Kraut oder Erz in deiner Nähe. Das ist standardmäßig ausgeschaltet; die FAQ erklären, was dabei mit der Interaktionstaste des Spiels geschieht.
- **Widget anzeigen, wenn keine Farm läuft** zeigt oder versteckt das Widget deiner Session. Die Leiste einer Farm erscheint immer. Das ist standardmäßig eingeschaltet. **Rüstung im Widget anzeigen** fügt den Zustand deines am stärksten abgenutzten Ausrüstungsteils hinzu, **Freie Taschenplätze im Widget anzeigen** den freien Platz in deinen Taschen. Diese beiden sind standardmäßig ausgeschaltet.

Im Reiter **Farms**:

- **Solo eine Dungeon-Farm automatisch starten** beginnt eine Farm, wenn du ohne Gruppe einen Dungeon betrittst, einmal pro Besuch. Verlässt du ihn ohne Beute, wird diese Farm verworfen. Das ist standardmäßig eingeschaltet.
- **Am Eingang eines Dungeons eine Farm vorschlagen** fragt, ob eine Farm beginnen soll, wenn du allein einen Dungeon betrittst, einmal pro Besuch. Das wirkt nur, wenn der automatische Start ausgeschaltet ist. Das ist standardmäßig eingeschaltet.
- **Solo: Farm nach der Endboss-Beute beenden** beendet eine Dungeon-Farm von selbst, nur solange du in keiner Gruppe bist, einige Sekunden nachdem du das Beutefenster des Endbosses geschlossen hast, außerhalb des Kampfes. Die Leiste fragt dann beim Endboss nicht mehr. Leben noch andere Bosse, plündere den Endboss zuletzt. Lässt du Beute liegen, läuft die Farm weiter und Murgold fragt, wenn du den Dungeon verlässt. Die Blackrockspitze, Stratholme und Düsterbruch haben mehrere Teile, jeder mit eigenem Endboss: Murgold fragt nach jedem Teil, und die Farm endet von selbst, sobald alle geschafft sind. In einer Gruppe fragt Murgold beim Endboss wie gewohnt. Kennt es den Endboss nicht, fragt es weiterhin nach jedem Boss. Das ist standardmäßig ausgeschaltet.
- **Auktionspreise** wählt das Addon, von dem die Preise kommen. **Automatisch** nimmt das erste, das einen Preis für deine Beute hat, in dieser Reihenfolge: Auctionator, TSM, Auctioneer, Profiteer. Ein Addon, das einer Farm schon Preise gegeben hat, bleibt ihre Quelle, solange es geladen ist, außer du wählst ein anderes. Eine Farm mischt nie die Preise von zwei Addons, und eine beendete Farm behält ihre eigenen. Wenn das gewählte Addon nicht geladen ist, nimmt Murgold kein anderes: Es nutzt die Händlerpreise. Diese Seite sagt dir, wenn dieses Addon fehlt.
- **Verkaufen und Entzaubern vergleichen** fügt jeder Farm mit Preisen des Auktionshauses den Reiter Entzaubern hinzu. Das ist standardmäßig eingeschaltet.
- **Meine Buffs und Verbrauchsgüter während einer Farm notieren** notiert deine Buffs für die Seite der Farm und die des Dungeons, und die Verbrauchsgüter, die du benutzt, für die Seite der Farm. Ausgeschaltet notiert und zeigt Murgold nichts davon. Das ist standardmäßig eingeschaltet.

## Screenshots

Die Bilder zeigen das Addon auf Englisch, außerhalb des Spiels gezeichnet. Die Charaktere, Farms und Preise sind erfunden.

![Mein Gold: was der Charakter besitzt und in den letzten 30 Tagen eingenommen und ausgegeben hat, sein Gold im Verlauf, woher es kommt, und die besten Farms](.github/readme/my-gold.png)

![Alle Farms, mit der Übersicht einer Farm in Zul'Farrak: Gold zu Auktions- und Händlerpreisen, Buffs, benutzte Verbrauchsgüter und Gold im Lauf der Zeit](.github/readme/farm.png)

### Während der Farm und am Ende

![Die Farmleiste mit ihrem Golddiagramm und das Ergebnisfenster einer beendeten Farm](.github/readme/bar.png)

### In der übrigen Zeit

![Das Widget mit dem Gold seit dem Login und dem Gold pro Stunde, und seine Details unter der Maus: Einnahmen und Ausgaben, die übrigen Dungeons dieser Stunde und die Farms dieser Session](.github/readme/widget.png)

### Verkaufen oder entzaubern

![Der Reiter Entzaubern einer Farm: eine Karte für jeden Gegenstand mit seinem Auktionspreis, seinem Händlerpreis und dem, was das Entzaubern bringen könnte](.github/readme/disenchanting.png)

### Offene Welt

![Eine Farm in Durotar mit ihrem Weg auf der Karte, den besten Funden und den Gegnern, von denen das Gold stammt](.github/readme/open-world.png)

### Sessions

![Seite der Sessions mit dem Gold der laufenden Session im Lauf der Zeit und seiner Herkunft](.github/readme/sessions.png)

![Alle Charaktere zusammen: was jeder eingenommen hat und jetzt besitzt und woher das Gold kommt, mit einer Farbe für jeden Charakter](.github/readme/all-characters.png)

### Dungeons

![Dungeons nach Gold pro Stunde sortiert, mit dem Gold im Lauf der letzten zehn Farms in Zul'Farrak und den besten Funden dort](.github/readme/dungeons.png)

### Forever-Design

![Seite Mein Gold im Murgold-Design und im Forever-Design, nebeneinander](.github/readme/themes.png)

![Seite der Gegner im Forever-Design, mit dem Gold und der Beute eines Gegners](.github/readme/forever-theme.png)

## FAQ

### Wie wird das Gold einer Farm gezählt?

Von den Preisen des Auktionshauses ist die Gebühr von 5 % schon abgezogen. Murgold nimmt den Händlerpreis, wenn er höher ist oder wenn ein Gegenstand keinen bekannten Auktionspreis hat oder dort nicht verkauft werden kann. Die Preise werden am Ende der Farm festgelegt, eine alte Farm behält also ihr Ergebnis.

In einer Gruppe zählt nur dein Anteil an den Münzen. Questbelohnungen, hergestellte Gegenstände, Käufe und Verkäufe zählen nicht.

### Was heißt „üblich“ bei einem Dungeon?

Es ist der Median des Goldes pro Stunde deiner letzten 20 Farms dort, die mindestens 5 Minuten gedauert haben. Mit einem Preis-Addon gelten die Preise des Auktionshauses, und nur Farms, die mit einem Preis-Addon aufgezeichnet wurden, zählen. Ohne Preis-Addon gelten die Händlerpreise, und alle zählen. Solo-Farms und Farms in einer Gruppe werden nie miteinander verglichen, ebenso wenig die Flügel des Scharlachroten Klosters. Ein einzelner Glücksfund ändert den Median kaum. Die Seite eines Dungeons nennt auch den Durchschnitt, inklusive Glücksfunden.

### Übersteht eine Farm ein `/reload` oder einen Logout?

Ja, und die Zeit offline zählt nicht. Nach einem `/reload` läuft die Farm weiter. Nach einem neuen Login ist sie pausiert, und die Leiste fragt, ob du sie behalten oder beenden willst. In ihrem Dungeon, oder in einer Zone, in der sie aufgezeichnet hat, setzt ein Klick sie fort. Kehrst du in den Dungeon einer pausierten Farm zurück, fragt die Leiste noch einmal. Das Spiel speichert die Daten von Addons nur beim Logout oder bei `/reload`, bei einem Absturz können also die laufende Farm und die laufende Session verloren gehen. Eine Farm ohne Beute wird nicht gespeichert.

### Warum gibt es nur ein Bild über Kräutern und Erzen?

Das Spiel meldet Addons immer nur ein Objekt, nämlich das, welches seine Interaktionstaste wählen würde. Du siehst ein Bild auf einmal, höchstens etwa 15 Meter entfernt.

Solange die Option eingeschaltet ist, aktiviert Murgold die Interaktionstaste und ihre Symbole und lässt sie weiter um dich herum suchen. Diese Werte gelten nur vorübergehend, deine eigenen Einstellungen werden nie überschrieben. Mit der Gamepad-Oberfläche oder wenn das Funkeln, die Strahlen oder das Angeln mit einer Taste von Blackthornes_Farmer eingeschaltet sind, lässt Murgold das alles aus.

## Feedback

Melde Fehler oder schlage Verbesserungen in den [GitHub Issues](https://github.com/bedhev-spec/Murgold/issues) vor.

## Rechtliches

Murgold steht unter der [MIT-Lizenz](LICENSE). Seine Schriften behalten ihre eigenen Lizenzen, in `Murgold/Media`. Die Chancen beim Entzaubern stammen aus dem [Warcraft Wiki](https://warcraft.wiki.gg/wiki/Disenchanting_tables) ([CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)) und wurden mit den Ergebnissen von Spielern auf Forever korrigiert ([Wowhead](https://www.wowhead.com/forever), Dezember 2026). Sie können stellenweise noch abweichen.

Murgold ist ein inoffizielles Fanprojekt. Es ist weder mit Blizzard Entertainment verbunden noch von Blizzard Entertainment unterstützt. World of Warcraft und Warcraft sind Marken von Blizzard Entertainment, Inc.
