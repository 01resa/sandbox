---
description: Ein Issue oder einen Pull Request mit Begruendung als "Won't do" schliessen und das Board nachziehen
---

Du verwirfst einen Vorgang: Ein Issue oder ein Pull Request wird mit
Begruendung geschlossen, ein verknuepfter Gegenpart auf Wunsch mit, und der
Board-Status wird auf *Won't do* gesetzt. Geschlossen wird **erst nach
ausdruecklicher Bestaetigung** durch den Nutzer.

## Auswahl

$ARGUMENTS

Issue- oder PR-Nummer bzw. -URL, optional gefolgt vom Grund, z. B.
`42 ueberholt durch #57`. Fehlt die Nummer, frage danach, bevor du beginnst.

## Schritt 0: Kontext ermitteln

Fuehre das zuerst aus und verwende die Ausgabe in allen weiteren Schritten:

```sh
echo "Verzeichnis: $(pwd)"
R="$(gh repo view "$(git remote get-url origin 2>/dev/null)" --json nameWithOwner -q .nameWithOwner 2>/dev/null)"
echo "Ziel-Repo:   ${R:-nicht ermittelbar (kein Git-Repository oder kein origin)}"
[ -n "$R" ] && gh repo view "$R" --json isFork,parent \
  -q 'if .isFork then "Fork:        ja, von \(.parent.owner.login)/\(.parent.name)" else "Fork:        nein" end'
W=${GITHUB_STATUS_WONT_DO:-"Won't do"}
echo "Board:       ${GITHUB_PROJECT_OWNER:-(kein Owner)} / ${GITHUB_PROJECT_NUMBER:-(keine Nummer)}, Feld ${GITHUB_PROJECT_STATUS_FIELD:-Status} -> $W"
git status -sb | head -20
```

Den Wert `Ziel-Repo` (`<owner>/<repo>`) gibst du bei **jedem** `gh`-Aufruf mit
`--repo` an bzw. setzt ihn in `repos/<Ziel-Repo>/...` ein.

Der Board-Zielwert `W` faellt auf `Won't do` zurueck, wenn
`GITHUB_STATUS_WONT_DO` leer ist - etwa in einem Container, der vor Einfuehrung
der Variable gestartet wurde. Schreibe ihn in Shell-Befehlen immer als
`${GITHUB_STATUS_WONT_DO:-"Won't do"}`: Ohne die inneren Anfuehrungszeichen
oeffnet der Apostroph ein Quoting, und die Shell bricht ab.

## Vorgehen

1. **Eintrag bestimmen.** Zuerst klaeren, ob die Nummer ein PR ist -
   `gh issue view` liefert auch fuer PRs ein Ergebnis und taugt dafuer nicht:

   ```sh
   gh api "repos/<Ziel-Repo>/issues/<nr>" --jq '{pr: (.pull_request != null), state, title}'
   ```

   Ist der Eintrag schon geschlossen, brich ab und nenne den Zustand.

2. **Gegenpart finden.**

   - **Issue:** offene PRs aus
     `gh issue view <nr> --repo <Ziel-Repo> --json closedByPullRequestsReferences`,
     zusaetzlich offene PRs mit dem Branch `feature/<nr>-*`:
     `gh pr list --repo <Ziel-Repo> --state open --json number,headRefName --jq '.[] | select(.headRefName | startswith("feature/<nr>-"))'`
   - **PR:** offene Issues aus
     `gh pr view <nr> --repo <Ziel-Repo> --json closingIssuesReferences,headRefName,headRepositoryOwner,isCrossRepository`

   Frage **je Gegenpart**, ob er mit geschlossen werden soll. Ein Issue, dessen
   PR verworfen wird, kann sinnvoll offen bleiben (neuer Anlauf) - nichts
   annehmen.

3. **Grund und Verweise.** Fehlt der Grund im Argument, frage danach. Frage
   ausserdem nach Verweisen (Folge-Issue, Duplikat, ersetzender PR); sie sind
   optional.

4. **Vorab pruefen.** Nur lesend:

   - **Label:** Wird ein PR geschlossen, pruefe
     `gh label list --repo <Ziel-Repo> --search wontfix --json name --jq '.[].name'`.
     Fehlt `wontfix`, wird es nach der Bestaetigung angelegt.
   - **Branch:** Wird ein PR geschlossen, frage, ob sein Branch geloescht
     werden soll. Kommt der PR aus einem anderen Repository
     (`isCrossRepository` true), wird der Branch **nie** geloescht. Ist der
     Branch lokal ausgecheckt und zeigt `git status` aus Schritt 0
     uncommittete Aenderungen, frage jetzt, wie damit verfahren werden soll.
   - **Board:** Ist es konfiguriert, ermittle wie in
     `/opt/agent-commands/_board.md` `PID`, `FID` und `OID` mit
     `V=${GITHUB_STATUS_WONT_DO:-"Won't do"}` - ohne `item-add` und ohne
     `item-edit`. Ist `OID` leer, fehlt die Status-Option: in der Vorschau
     deutlich vermerken.

5. **Vorschau und Bestaetigung.** Zeige alle betroffenen Eintraege und warte
   auf ein ausdrueckliches Ja. Ohne Ja: Abbruch ohne Aenderung.

   ```
   Issue:      #<nr> <titel> wird geschlossen (not planned) | bleibt offen | -
   PR:         #<pr> <titel> bekommt Label wontfix und wird geschlossen | bleibt offen | -
   Label:      wontfix vorhanden | wird angelegt
   Branch:     <headRefName> wird remote und lokal geloescht | bleibt | fremdes Repository, bleibt
   Board:      Status -> <Zielwert aus Schritt 0> | Option fehlt, siehe unten | nicht konfiguriert
   Grund:      <Grund>
   Verweise:   <#nr, ...> | -
   ```

6. **Kommentar.** Ein Text fuer jeden geschlossenen Eintrag, nach
   `/opt/agent-commands/_style.md`. Erste Zeile ist der Marker:

   ```
   **Verworfen**

   <Grund in 1-3 Saetzen>

   - Verweise: <#nr, ...>             (Zeile weglassen, wenn leer)
   - Mit verworfen: #<gegenpart>      (Zeile weglassen, wenn leer)
   - Wieder oeffnen:
     - `gh issue reopen <nr> --repo <Ziel-Repo>`
     - `gh pr reopen <pr> --repo <Ziel-Repo>`
   ```

   Unter *Wieder oeffnen* steht je geschlossenem Eintrag eine Zeile - beim
   Paar Issue und PR beide, in beiden Kommentaren; bleibt der Gegenpart offen,
   nur die eigene.

7. **Schliessen.** Den Kommentar **nie** als Argument in `"..."` uebergeben:
   Die Shell fuehrt die Backticks der Zeile *Wieder oeffnen* sonst als Befehl
   aus - der Text geht verloren, und `gh issue reopen` laeuft tatsaechlich.
   Stattdessen den Text je Eintrag mit einem Heredoc mit `'EOF'` (keine
   Ersetzung) in eine Datei schreiben, als Kommentar posten und danach ohne
   `--comment` schliessen. Das schliessende `EOF` steht beim Ausfuehren am
   Zeilenanfang, ohne die Einrueckung dieser Liste:

   ```sh
   K="$(mktemp)"
   cat > "$K" <<'EOF'
   <Kommentar aus Schritt 6>
   EOF

   # Issue
   gh issue comment <nr> --repo <Ziel-Repo> --body-file "$K"
   gh issue close <nr> --repo <Ziel-Repo> --reason "not planned"

   # PR
   gh label create wontfix --repo <Ziel-Repo> --color ffffff \
     --description "This will not be worked on"          # nur, falls es fehlt
   gh pr edit <pr> --repo <Ziel-Repo> --add-label wontfix
   gh pr comment <pr> --repo <Ziel-Repo> --body-file "$K"
   gh pr close <pr> --repo <Ziel-Repo> [--delete-branch]
   ```

   `--delete-branch` nur nach Ja in Schritt 4. Es loescht den Remote-Branch
   und den lokalen; ist er ausgecheckt, wechselt `gh` vorher auf den
   Standard-Branch. Scheitert ein Aufruf, brich ab und nenne die Meldung -
   bereits Geschlossenes bleibt geschlossen und wird in der Zusammenfassung
   genannt.

8. **Board.** Setze den Status nach `/opt/agent-commands/_board.md` auf
   den Zielwert aus Schritt 0, also `V=${GITHUB_STATUS_WONT_DO:-"Won't do"}`
   statt `V="$GITHUB_STATUS_WONT_DO"`:

   - **Issues:** wie dort beschrieben, inklusive `item-add`.
   - **PRs:** nur, wenn sie schon auf dem Board liegen - ist `IID` leer, kein
     `item-add`, sondern ueberspringen.

   Fehlt die Status-Option (`OID` leer), kein Abbruch, aber in der
   Zusammenfassung **deutlich** melden und beschreiben, wie man sie anlegt:
   Board oeffnen -> Spaltenkopf oder Feld `<GITHUB_PROJECT_STATUS_FIELD>` ->
   *Edit field* (bzw. *Settings -> Fields -> Status*) -> *Add option* mit genau
   dem Zielwert aus Schritt 0. Fuer die jetzt geschlossenen Eintraege den
   Status danach von Hand auf dem Board setzen - ein erneuter Aufruf bricht
   bei geschlossenen Eintraegen ab.

9. **Zusammenfassung.** Fuenf bis zehn Zeilen: geschlossene Eintraege mit Link,
   Label, geloeschte Branches, Board-Status, und alles, was nicht geklappt hat.

## Regeln

- Nie ohne ausdrueckliche Bestaetigung schliessen; eine Bestaetigung gilt nur
  fuer die gezeigten Eintraege.
- Nichts loeschen ausser dem Branch des verworfenen PRs, und nur nach Ja.
- Kein Merge, kein Commit, kein `git push --force`.
- Ist die Lage unklar (mehrere PRs, fremdes Repository), frage nach, statt
  anzunehmen.
- Texte fuer GitHub folgen `/opt/agent-commands/_style.md` - lies die Datei,
  bevor du den ersten schreibst.
- Antworte auf Deutsch.
