---
description: Stilregel fuer Texte auf GitHub - kein Befehl, wird von den sb-Befehlen gelesen
---

Diese Datei ist **kein Befehl**. Sie legt fest, wie die `sb-`-Befehle Texte
fuer GitHub schreiben: Issues, Umsetzungsplaene, PR-Beschreibungen, Reviews und
Antworten in Review-Threads. Wurde sie direkt aufgerufen, sage das und tue
nichts weiter.

Ziel: Der Text bleibt praezise, das Wesentliche ist aber auf einen Blick
erfassbar.

## Kurzfassung

- Jeder Text beginnt mit einer Kurzfassung in **1-3 Saetzen**: was ist das
  Ergebnis, was muss der Leser wissen oder tun.
- Marker-Zeilen bleiben die **erste** Zeile, die Kurzfassung folgt direkt
  danach. Marker sind z. B. `## Umsetzungsplan`, `### Umsetzungsplan
  aktualisiert`, `## Review` mit der Empfehlungszeile, `**Umgesetzt**`,
  `**Widersprochen**`, `**Zurueckgestellt**`, `**Bleibt offen**`,
  `**Verworfen**`. Die Befehle
  finden ihre Texte an diesen Zeilen wieder - nie umformulieren oder
  voranstellen.

## Einklappen

Herleitungen, verworfene Wege, Logs, Testausgaben und Versionshistorien gehoeren
in einen einklappbaren Block:

```
<details><summary>Testausgabe</summary>

...
</details>
```

Die Leerzeile nach `<summary>` ist noetig, damit GitHub Markdown darin
darstellt. Was der Leser zum Entscheiden braucht, steht ausserhalb.

## Laengen

Richtwerte, gezaehlt ohne eingeklappte Bloecke:

| Text | Umfang |
|---|---|
| Issue | Kurzfassung + Abschnitte der Vorlage, je Abschnitt wenige Stichpunkte |
| Umsetzungsplan | hoechstens ca. 30 Zeilen |
| PR-Beschreibung | Kurzfassung + Aenderungen als Stichpunkte + Test-Nachweis |
| Review | Empfehlung + Kurzfassung + Tabelle + Befunde; *Lokale Pruefung* eingeklappt |
| Antwort im Review-Thread | Marker + 1-2 Saetze + Commit-Link |

Wird ein Richtwert ueberschritten, zuerst einklappen, dann kuerzen.

## Was begruendet wird

- Nur, was sich **nicht** aus Code, Diff oder Issue ablesen laesst: Annahmen,
  Abwaegungen, bewusste Abweichungen.
- Inhalte aus Issue, Plan oder Diff werden **verlinkt**, nicht wiederholt:
  `datei.ext:42`, Commit-SHA, `#<nr>`, Kommentar-Link.

## Form

- Stichpunkte statt Fliesstext; ein Gedanke je Punkt.
- Keine Floskeln: kein "Gerne", "Ich habe ...", "Zusammenfassend",
  "Hiermit", kein Dank, keine Wiederholung der Aufgabe.
- Fachbegriffe und Namen wie im Code; Dateien, Befehle und Werte in
  Backticks.

## Geltungsbereich

Die Regel gilt fuer Texte, die auf GitHub landen. Die Zusammenfassung im
Terminal am Ende eines Befehls folgt den Vorgaben des jeweiligen Befehls.
