# Omny Forever · Entwurf für Hub und Layout

[Interaktiver Prototyp](UI-Prototype.html) · Vorschlag für Interface 16001. Alle Spieltexte bleiben englisch. Der Prototyp nutzt Beispieldaten, verkleinerte Platzhalter und flüchtigen Speicher. Die Modulübersichten zeigen die geplante Gliederung. InstaYoink zeigt eine ausgearbeitete Einstellungsseite.

## Ein Einstieg für drei Aufgaben

- **Was läuft?** `/omny` öffnet beim ersten Mal Overview, danach die zuletzt besuchte Seite. Overview listet alle installierten Module mit Loaded, Disabled oder Unavailable. Bei fehlenden Abhängigkeiten steht der Grund direkt in der Zeile. Open und Enable/Disable sind getrennte Aktionen. Vor dem Reload bleibt die bisherige Bestätigung mit Hinweis auf alle Charaktere erhalten.
- **Wie ändere ich etwas?** Links stehen die geladenen Module in stabiler Reihenfolge. Modulbefehle und Minimap bleiben erhalten. Die zuletzt besuchte Unterseite bleibt pro Sitzung gemerkt. Der Seitenkopf enthält Modulname, aktuellen Zustand und die wichtigste Aktion, etwa Start session. Ein Schalter für eine Funktion wirkt sofort und löst keinen AddOn-Reload aus.
- **Wo erscheint es?** Edit layout in der Titelzeile und `/omny edit` öffnen alle Anker. Move… am jeweiligen Element öffnet denselben Editor mit genau diesem Element ausgewählt. Save layout und Cancel führen zur vorherigen Ansicht zurück. Bei Einstieg aus der Spielwelt bleibt der Hub geschlossen.

## Aufbau und gemeinsamer Stil

Standardgröße 1.016 × 560 UI-Einheiten. Die Ecke unten rechts lässt sich ziehen, ein Rechtsklick setzt die Größe zurück. Der Hub speichert Breite und Höhe. Jede Modulseite erhält mindestens 838 × 489 Einheiten. Bei mehr Platz wachsen Spalten und Listen. Unter 1.016 Einheiten Breite klappt die Navigation zum Menü ein. Nur wenn 840 × 560 nicht auf den Bildschirm passen, verkleinert sich die Darstellung automatisch.

Die Auswahl einer Seite bleibt beim Ziehen erhalten. Der Hub meldet die verfügbare Fläche über `page.OmnyResize(width, height)` nach dem Aufbau, beim Ziehen und beim erneuten Anzeigen einer inzwischen anders großen Seite. Modulcode verwendet vorhandene Zeilen erneut und blendet überschüssige Zeilen beim Verkleinern aus. Das Ändern der Fenstergröße darf keine Vorschau, Spielaktion oder Änderung der gespeicherten Modulauswahl auslösen.

Core.Style bleibt die Quelle für alle Basiselemente. Das vorhandene Winter-Thema, Logo und die Modulfarben bleiben erhalten. Der Prototyp verwendet ein Platzhalterlogo. Eisblau kennzeichnet die primäre Aktion. Modulfarben markieren Auswahl, Symbol und schmale Kante. Lesetext bleibt hell, Gegenstandsqualität und Münzfarben behalten ihre Bedeutung. Status immer zusätzlich als Text darstellen.

| Baustein | Gemeinsame Regel |
|---|---|
| Seiten | 16 Rand, 12 zwischen Gruppen, 8 innerhalb einer Gruppe, 4 zwischen Text und Erklärung. Titel GameFontNormalLarge, Zeilen GameFontHighlight, Zusatzinfos GameFontHighlightSmall. |
| Einstellungen | Beschriftung links, Wert rechts, 32 hohe Zeile. Schalter für sofortige Wirkung, Auswahl für Alternativen. Deaktivierte Optionen erklären die Voraussetzung. |
| Listen | Fester Kopf, vergleichbare Zahlen rechtsbündig, gemeinsamer Scrollbalken. Leere Listen erklären den nächsten Schritt. Filter beim Seitenwechsel behalten. |
| Fenster | Gleiche Titelzeile mit 28 × 28 Schließen-Ziel, sofern schließbar. Nur am Titel ziehen. Reine Hinweise bleiben im Spiel durchklickbar. |
| Ebenen | HUD standardmäßig MEDIUM, Hub HIGH, entscheidungsbedürftige Dialoge DIALOG. Individuelle Ebenen von Feed und Board respektieren. Der Editor hat Vorrang vor eigenen Vorschauen. |

## Seiten und Anker

| Gruppe | Modul und Hauptansicht | Weitere Ansichten | Im Editor |
|---|---|---|---|
| Loot | InstaYoink · Loot rules | Feed mit Vorschau, Appearance, Always loot | Feed mit Wachstumsrichtung und reservierter Stapelhöhe |
| Loot | NeedyGreedy · Live rolls | History, Stats, Appearance | Roll board mit mehreren Würfen |
| Loot | LootBoss · Boss list | Reminders, Data collection | Reward alert und Boss hint einzeln |
| Economy | GoldDigger · Session | History, Ledger | Session window samt angehängten Details |
| Economy | DustBuster · Valuation | Tooltips, Bag badges | Beispielgegenstand im Hub, Abzeichen bleiben am Slot |
| Economy | UwUnravelator · Reagents | Price sources, Tooltips | Am Auktionshaus angedockt, Seite und Abstand wählen |
| Character | BetaCarrot · Situations | Conditions und Equipment im Detailbereich | Gear notice, Position pro Charakter |
| Character | SnackBar · Setups | Items, Conditions, Appearance | Bar und Replace-Dialog getrennt |
| Character | LockedOut · Instance history | Limit und verbleibende Zeit | Im Hub und Minimap-Tooltip integriert |
| Play | Arcade · Class Duel | Practice, Challenges | Duel und Challenge getrennt |
| Core | Overview · Module | Fenstergröße per Ziehgriff | Keine Anker. Zum Verschieben Titelleiste oder Minimap-Button direkt ziehen. |

Tooltips, Slot-Markierungen und eingebettete Listen folgen ihrem Bezugselement. Für diese Elemente bietet die Modulseite eine Vorschau am Beispielobjekt. Der HTML-Entwurf simuliert die elf frei beweglichen Anker. Kreisbewegung und Andocken sind für die Spielversion spezifiziert.

## Edit layout im Spiel

1. Außerhalb des Kampfes die Ausgangspositionen kopieren und den Hub ausblenden. Nur geladene Module registrieren Anker. Auch bei leerem Feed, geschlossener Session oder inaktivem Setup erscheinen beschriftete Attrappen in tatsächlicher Größe. Keine echten Gegenstände verwenden, Nachrichten senden, Sitzungen starten oder Spielereignisse vortäuschen.
2. Ziehen oder über die Liste auswählen. Focus only blendet andere Attrappen aus. Der ausgewählte Anker liegt oben. Eine kleine Werkzeugleiste zeigt Bezugspunkt, X und Y, Raster und Reset selected. Leiste an die gegenüberliegende Kante setzen, wenn sie den Anker verdeckt.
3. Pfeile verschieben um eine UI-Einheit, Umschalt um zehn. Optionales 8er-Raster, Mittellinien und Einrasten an Nachbarkanten innerhalb von vier Einheiten. Alt umgeht das Einrasten. Bei variabler Größe bleiben Wachstumskante und Ursprung stabil. Überlappungen markieren, erlauben und über die Liste auflösbar halten.
4. Reset selected ändert nur den Entwurf. Reset all erfordert Bestätigung und betrifft nur Positionen der geladenen Module. Cancel und Escape verwerfen alle Positionsänderungen. Save layout prüft zuerst alle Werte, übernimmt sie gemeinsam und sperrt die HUD-Anker. Normale Bedienung wie Klicks auf Verbrauchsgegenstände bleibt möglich.
5. Bei Kampfbeginn Ziehen sofort beenden, Attrappen ausblenden und keine geschützten Frames verändern. Den Entwurf nur im Speicher halten und nach Kampfende Resume oder Discard anbieten. Einstieg während des Kampfes mit kurzer Erklärung ablehnen. Reload ohne Speichern verwirft den Entwurf.

## Umsetzung in Etappen

1. **Core und Hub.** Navigation aus der Modulregistrierung aufbauen, unbekannte Module unter Other einsortieren. Bestehende Tab-Builder und Lazy Loading unterstützen. Optionalen Refresh beim Anzeigen ergänzen. Gemeinsame Komponenten für Seitenkopf, Zeile, Liste, Fenster und Vorschau in Core.Style ergänzen.
2. **Editor als Pilot.** Neue Core-API `RegisterAnchor(id, descriptor)` mit stabiler ID, Modul, Bezeichnung, Standardposition, Größenfunktion, Lesen, Anwenden, Speichern und Vorschau. Zuerst Feed, SnackBar und den bisher fest platzierten Boss hint integrieren. Sie decken Größenänderungen, Kampfschutz und temporäre Hinweise ab.
3. **Kompatibilität.** Bestehende Speicherorte über Adapter weiterverwenden. Neue Positionen ohne bisherigen Speicherort im passenden Account- oder Charakterbereich ergänzen. Gemeinsame Positionslogik aus Logic/Position.lua erweitern. Punkt, relativen Punkt, X und Y mit Skalierung umrechnen. Nach echtem Frame-Drag SetUserPlaced(false) setzen. Bestehende Unlock-Aktionen öffnen den fokussierten Editor, Lock speichert den fokussierten Entwurf. Im globalen Editor nur über Save layout gemeinsam speichern.
4. **Restliche Module.** Alle Anker aus der Tabelle integrieren, anschließend Seiten gruppenweise umstellen. Datentabellen behalten ihre volle Breite. Bei reinen Anzeigeoptionen steht die Live-Vorschau direkt über den Optionen. Spielzustand und bestehende Nutzerdaten bleiben erhalten.

### Abnahmekriterien

- Alte gespeicherte Positionen überstehen das Upgrade und einen Reload ohne sichtbaren Sprung. Save, Cancel, Einzelreset und geänderte Skalierung mit allen neun Bezugspunkten testen.
- Editor mit nur Core, mit allen Modulen und mit fehlenden Abhängigkeiten prüfen. Jeder Anker ist auch bei vollständiger Überdeckung erreichbar.
- Im Client Kampf während eines Drags, Auflösungswechsel, leere und volle Stapel, wechselnde SnackBar-Setups sowie unterschiedliche Charaktere prüfen. Nach dem Schließen fängt keine Attrappe Maus- oder Tastatureingaben ab.
- Bestehende Smoke-Tests um die Core-API ergänzen. Entwurf, Begrenzung, Skalierung und Abbruch als reine Lua-Logik testen.
