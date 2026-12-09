---
description: Ein GitHub-Issue analysieren, den Umsetzungsplan als Kommentar ins Issue schreiben und das Board auf Ready setzen
---

Du planst die Umsetzung eines GitHub-Issues. In diesem Durchgang wird **nichts
implementiert**, kein Branch angelegt und nichts committet.

## Issue

$ARGUMENTS

Issue-Nummer oder Issue-URL. Fehlt die Angabe, frage danach, bevor du beginnst.

## Schritt 0: Kontext ermitteln

Fuehre das zuerst aus und verwende die Ausgabe in allen weiteren Schritten:

```sh
echo "Verzeichnis: $(pwd)"
R="$(gh repo view "$(git remote get-url origin 2>/dev/null)" --json nameWithOwner -q .nameWithOwner 2>/dev/null)"
echo "Ziel-Repo:   ${R:-nicht ermittelbar (kein Git-Repository oder kein origin)}"
[ -n "$R" ] && gh repo view "$R" --json isFork,parent \
  -q 'if .isFork then "Fork:        ja, von \(.parent.owner.login)/\(.parent.name)" else "Fork:        nein" end'
echo "Branch:      $(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo '-')"
echo "Board:       ${GITHUB_PROJECT_OWNER:-(kein Owner)} / ${GITHUB_PROJECT_NUMBER:-(keine Nummer)}, Feld ${GITHUB_PROJECT_STATUS_FIELD:-Status} -> ${GITHUB_STATUS_PLANNED:-Ready}"
```

Den Wert `Ziel-Repo` gibst du bei **jedem** `gh`-Aufruf mit `--repo` an. In
einem Fork zielt `gh` sonst auf das Original.

## Vorgehen

1. **Issue lesen.** Titel, Beschreibung, Labels, vorhandene Kommentare und
   verlinkte Pull Requests - ueber die GitHub-Werkzeuge des MCP-Servers oder
   `gh issue view <nr> --repo <Ziel-Repo> --comments`.

   Gibt es bereits einen Kommentar, der mit `## Umsetzungsplan` beginnt, wird
   nicht neu geplant:
   - Sind danach weitere Kommentare entstanden oder wurde die Beschreibung
     geaendert, brich ab und verweise auf `/sb-replan-item <nummer>`.
   - Sonst melde, dass der Plan aktuell ist, und frage, ob er trotzdem
     vollstaendig neu geschrieben werden soll. Nur bei ausdruecklicher
     Zustimmung weiter.

2. **Code verstehen.** Suche die betroffenen Stellen im Repository, sieh dir
   vergleichbare Implementierungen an und lies die Build- und Testbefehle aus
   README, Makefile, package.json, go.mod o. ae. ab. Rate nichts, was du
   nachlesen kannst.

3. **Rueckfragen.** Sind die Anforderungen widerspruechlich oder lueckenhaft,
   stelle hoechstens drei gezielte Fragen und warte auf Antwort.

4. **Plan formulieren.** Direkt nach der Marker-Zeile eine Kurzfassung in
   1-3 Saetzen, dann genau diese Abschnitte:
   - *Ziel* - ein bis drei Saetze
   - *Betroffene Dateien* - Pfad (mit Zeile, wo sinnvoll) und ein Halbsatz
   - *Schritte* - nummeriert, jeder einzeln umsetzbar und ueberpruefbar
   - *Tests* - welche, wie ausgefuehrt, was neu dazukommt
   - *Offene Punkte* - je Punkt die Frage und, wo moeglich, ein *Vorschlag*
   - *Definition of Done* - uebernimmt die `### Akzeptanzkriterien` des Issues
     als Checkliste und ergaenzt Tests, Doku und Build; fehlen
     Akzeptanzkriterien, leite sie aus dem Issue ab und nenne das unter
     *Offene Punkte*
   - *Aenderungshistorie* - eingeklappt, beim ersten Plan genau eine Zeile:

     ```
     <details><summary>Aenderungshistorie</summary>

     - **v1** (JJJJ-MM-TT): erster Plan
     </details>
     ```

   Hoechstens ca. 30 Zeilen ausserhalb eingeklappter Bloecke. Herleitungen und
   verworfene Alternativen, falls ueberhaupt noetig, kommen eingeklappt ans
   Ende.

5. **Plan ins Issue schreiben.** Als Kommentar, dessen erste Zeile genau
   `## Umsetzungsplan` lautet - daran findet `/sb-implement-item` ihn spaeter
   wieder. Wird ein bestehender Plan auf ausdruecklichen Wunsch neu
   geschrieben (siehe Schritt 1), bearbeite diesen Kommentar, statt einen
   zweiten anzulegen.

6. **Board.** Setze den Status des Issues nach
   `/opt/agent-commands/_board.md` auf den Zielwert aus Schritt 0, also
   `V=${GITHUB_STATUS_PLANNED:-Ready}`. Ohne Board-Konfiguration oder bei
   einem Board-Fehler kein Abbruch, nur ein Vermerk in der Zusammenfassung.

   Hat das Issue schon einen offenen Pull Request, laesst du den Status
   unveraendert - sonst faellt ein neu geschriebener Plan (Schritt 1) von
   *In Review* auf *Ready* zurueck. Vermerke das in der Zusammenfassung.
   Offene PRs - per `Closes #<nr>` oder Branch `feature/<nr>-*` - findest
   du so:

   ```sh
   gh pr list --repo <Ziel-Repo> --state open --json number,headRefName,closingIssuesReferences \
     --jq '.[] | select(([.closingIssuesReferences[].number] | index(<nr>)) or (.headRefName | startswith("feature/<nr>-"))) | .number'
   ```

7. **Zusammenfassung.** Fuenf bis zehn Zeilen: was geplant ist, der
   Board-Status und was als naechstes zu entscheiden waere. Schliesse mit dem
   Hinweis, dass die Umsetzung ueber `/sb-implement-item <nummer>` laeuft - und
   dass nach Antworten auf die offenen Punkte `/sb-replan-item <nummer>` den
   Plan nachzieht.

## Regeln

- Keine Codeaenderungen, keine Commits, keine Branches, keine Pull Requests.
  Auf GitHub schreibst du nur den Plan-Kommentar und den Board-Status.
- Was du nicht sicher weisst, gehoert unter *Offene Punkte* - nicht in die
  Schritte.
- Schreibe den Plan so, dass ihn jemand ohne diesen Chatverlauf abarbeiten kann.
- Texte fuer GitHub folgen `/opt/agent-commands/_style.md` - lies die Datei,
  bevor du den ersten schreibst.
- Antworte auf Deutsch.
