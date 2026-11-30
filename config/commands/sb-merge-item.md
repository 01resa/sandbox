---
description: Einen freigegebenen Pull Request per Squash mergen, das Issue schliessen, das Board auf Done setzen und aufraeumen
---

Du schliesst einen Vorgang ab: Der Pull Request zu einem Issue wird nach
erfolgreicher Pruefung per Squash in den Ziel-Branch gemergt, das Issue
geschlossen, der Board-Status gesetzt und der lokale Stand aufgeraeumt. Gemergt
wird **erst nach ausdruecklicher Bestaetigung** durch den Nutzer.

## Issue

$ARGUMENTS

Issue-Nummer oder Issue-URL. Eine PR-Nummer wird ebenfalls angenommen (siehe
Schritt 1). Fehlt die Angabe, frage danach, bevor du beginnst.

## Schritt 0: Kontext ermitteln

Fuehre das zuerst aus und verwende die Ausgabe in allen weiteren Schritten:

```sh
echo "Verzeichnis: $(pwd)"
R="$(gh repo view "$(git remote get-url origin 2>/dev/null)" --json nameWithOwner -q .nameWithOwner 2>/dev/null)"
echo "Ziel-Repo:   ${R:-nicht ermittelbar (kein Git-Repository oder kein origin)}"
[ -n "$R" ] && gh repo view "$R" --json isFork,parent \
  -q 'if .isFork then "Fork:        ja, von \(.parent.owner.login)/\(.parent.name)" else "Fork:        nein" end'
echo "Ziel-Branch: ${GIT_DEFAULT_BRANCH:-main}"
echo "Board:       ${GITHUB_PROJECT_OWNER:-(kein Owner)} / ${GITHUB_PROJECT_NUMBER:-(keine Nummer)}, Feld ${GITHUB_PROJECT_STATUS_FIELD:-Status} -> ${GITHUB_STATUS_DONE:-Done}"
git status -sb | head -20
```

Den Wert `Ziel-Repo` (`<owner>/<repo>`) gibst du bei **jedem** `gh`-Aufruf mit
`--repo` an bzw. setzt ihn in `repos/<Ziel-Repo>/...` ein.

## Vorgehen

1. **Issue und PR bestimmen.** Zuerst klaeren, ob die Nummer ein PR ist -
   `gh issue view` liefert auch fuer PRs ein Ergebnis und taugt dafuer nicht:

   ```sh
   gh api "repos/<Ziel-Repo>/issues/<nr>" --jq '.pull_request != null'
   ```

   Bei `true` ist `<nr>` der PR. Das Issue kommt dann aus

   ```sh
   gh pr view <nr> --repo <Ziel-Repo> --json closingIssuesReferences --jq '.closingIssuesReferences[].number'
   ```

   Kein Issue -> Abbruch; mehrere -> nachfragen, welches gemeint ist. Mit der
   Issue-Nummer geht es weiter wie bei einem Issue-Argument.

   Bei `false` ist `<nr>` das Issue:

   ```sh
   gh issue view <nr> --repo <Ziel-Repo> --json number,title,state,url,closedByPullRequestsReferences
   ```

   Von den verknuepften PRs zaehlen nur offene. Ist keiner offen, pruefe
   zusaetzlich offene PRs mit dem Branch `feature/<nr>-*`. Kein PR -> Abbruch
   mit Verweis auf `/sb-implement-item <nr>`; mehrere -> Abbruch mit Liste,
   der Nutzer soll den ueberzaehligen schliessen.

2. **Vorab-Pruefung.** Daten zum PR:

   ```sh
   gh pr view <pr> --repo <Ziel-Repo> --json number,title,url,isDraft,mergeable,baseRefName,headRefName,headRefOid,commits,reviews
   gh pr checks <pr> --repo <Ziel-Repo>
   ```

   Offene Threads holst du mit der GraphQL-Abfrage aus
   `/opt/agent-commands/sb-review-pr.md`, Schritt 2. Ein Thread ist
   **beantwortet**, wenn sein letzter Kommentar mit `**Umgesetzt**`,
   `**Widersprochen**` oder `**Zurueckgestellt**` beginnt.

   Pruefe **alle** Bedingungen und nenne jede verletzte mit Grund und dem
   Befehl, der weiterhilft - nicht nur die erste:

   | Bedingung | Verletzt -> |
   |---|---|
   | PR ist kein Entwurf (`isDraft` false) | PR fertigstellen, dann `/sb-review-pr <pr>` |
   | Es gibt ein Review, dessen erste Zeile `## Review` lautet | `/sb-review-pr <pr>` |
   | Das letzte `## Review` ist juenger als der letzte Commit | `/sb-review-pr <pr>` |
   | Seine Empfehlung lautet *mergebar* oder *mergebar nach manueller Pruefung* | `/sb-address-review <pr>` |
   | `gh pr checks` meldet alles gruen oder "no checks reported" (keine CI) | `/sb-address-review <pr>`; laufen Checks noch: abwarten |
   | Keine offenen, unbeantworteten Review-Threads | `/sb-address-review <pr>` |
   | `mergeable` ist nicht `CONFLICTING` | Ziel-Branch in den PR-Branch holen, dann `/sb-review-pr <pr>` |

   Ist eine Bedingung verletzt: **Abbruch** - nichts mergen, nichts schreiben.
   Ist `mergeable` `UNKNOWN`, einmal kurz warten und neu abfragen; bleibt es
   dabei, mit diesem Grund abbrechen.

   *Mergebar nach manueller Pruefung*: Zeige die Punkte unter
   `### Manuelle Pruefung` aus dem Review und frage, ob sie erledigt sind. Nur
   ein ausdrueckliches Ja gilt als Freigabe, sonst Abbruch.

   Beantwortete, aber nicht aufgeloeste Threads blockieren nicht; nenne ihre
   Anzahl in der Vorschau.

   **Arbeitsstand.** Ist der PR-Branch lokal ausgecheckt, wechselt
   `gh pr merge --delete-branch` in Schritt 4 selbst auf den Ziel-Branch.
   Zeigt `git status` aus Schritt 0 uncommittete Aenderungen, frage deshalb
   **jetzt**, wie damit verfahren werden soll (committen, `git stash`,
   abbrechen) - nicht erst beim Aufraeumen.

3. **Vorschau und Bestaetigung.** Zeige, was geschehen wird, und warte auf
   ein ausdrueckliches Ja. Ohne Ja: Abbruch ohne Aenderung.

   ```
   PR:         #<pr> <titel> (<headRefName> -> <baseRefName>)
   Merge:      Squash, Betreff "<PR-Titel> (#<pr>)"
   Issue:      #<nr> wird geschlossen
   Board:      Status -> <GITHUB_STATUS_DONE> | nicht konfiguriert
   Branch:     <headRefName> wird remote und lokal geloescht
   Lokal:      <Ziel-Branch> wird aktualisiert; Arbeitsstand sauber | <Entscheidung aus Schritt 2>
   Hinweise:   <beantwortete Threads, manuelle Pruefung bestaetigt, ...>
   ```

4. **Mergen.**

   ```sh
   gh pr merge <pr> --repo <Ziel-Repo> --squash --delete-branch \
     --match-head-commit <headRefOid>
   ```

   `--match-head-commit` verhindert, dass ein Commit gemergt wird, der nach der
   Pruefung dazugekommen ist. Scheitert der Merge, brich ab und nenne die
   Meldung - nichts erneut versuchen, nichts erzwingen.

   `--delete-branch` loescht den Remote-Branch und den lokalen. Ist der
   PR-Branch gerade ausgecheckt, wechselt `gh` vorher auf den Ziel-Branch -
   deshalb die Pruefung des Arbeitsstands in Schritt 2.

5. **Issue schliessen.** `Closes #<nr>` im PR-Text schliesst das Issue in der
   Regel schon beim Merge. Pruefe den Zustand und schliesse nur, wenn es noch
   offen ist:

   ```sh
   gh issue view <nr> --repo <Ziel-Repo> --json state -q .state
   gh issue close <nr> --repo <Ziel-Repo> --reason completed --comment "Erledigt mit #<pr>."
   ```

6. **Board.** Setze den Status nach `/opt/agent-commands/_board.md` auf
   `GITHUB_STATUS_DONE`. Ohne Board-Konfiguration oder bei einem Board-Fehler
   kein Abbruch, nur ein Vermerk in der Zusammenfassung.

7. **Lokal aufraeumen.** Der Arbeitsstand ist seit Schritt 2 geklaert. Hat
   `gh` schon auf den Ziel-Branch gewechselt, entfaellt `git switch`:

   ```sh
   git switch <Ziel-Branch>
   git pull --ff-only
   git fetch --prune
   git branch -D <headRefName>   # nur, falls er lokal noch existiert
   ```

   `-D` ist hier noetig: Nach einem Squash-Merge haelt `git branch -d` den
   Branch faelschlich fuer ungemergt. Loesche nur den Branch dieses PRs.
   Scheitert `git pull --ff-only`, weil der lokale Ziel-Branch eigene Commits
   hat, melde das und lass ihn unveraendert.

8. **Zusammenfassung.** Fuenf bis zehn Zeilen: Merge-Commit (SHA und Link),
   Issue-Zustand, Board-Status, geloeschte Branches, aktueller lokaler Stand
   und alles, was nicht geklappt hat.

## Regeln

- Nie ohne ausdrueckliche Bestaetigung mergen; eine Bestaetigung gilt nur
  fuer den gezeigten PR und Stand.
- Nur Squash-Merge. Kein `--admin`, kein `--auto`, kein Umgehen von
  Branch-Schutzregeln, kein `git push --force`.
- Nichts loeschen ausser dem Branch des gemergten PRs.
- Ist die Lage unklar (mehrere PRs, fremder Ziel-Branch, Fork-PR aus einem
  anderen Repository), frage nach, statt anzunehmen.
- Texte fuer GitHub folgen `/opt/agent-commands/_style.md` - lies die Datei,
  bevor du den ersten schreibst.
- Antworte auf Deutsch.
