---
description: Bausteine fuer das Project-Board - kein Befehl, wird von den sb-Befehlen gelesen
---

Diese Datei ist **kein Befehl**. Sie beschreibt, wie die `sb-`-Befehle den
Status eines Issues auf dem GitHub-Project-Board setzen. Wurde sie direkt
aufgerufen, sage das und tue nichts weiter.

Ein Befehl, der den Status setzt, nennt nur den Zielwert, z. B.
`GITHUB_STATUS_DONE`, und arbeitet dann die Schritte unten ab.

## Konfiguration

Die Werte kommen aus der `.env` und stehen im Container als Umgebungsvariablen
bereit:

| Variable | Bedeutung | Voreinstellung |
|---|---|---|
| `GITHUB_PROJECT_OWNER` | Organisation oder Nutzer, dem das Board gehoert | - |
| `GITHUB_PROJECT_NUMBER` | Nummer aus der Board-URL | - |
| `GITHUB_PROJECT_STATUS_FIELD` | Name des Statusfelds | `Status` |
| `GITHUB_STATUS_PLANNED` | Spalte nach dem Planen | `Ready` |
| `GITHUB_STATUS_IN_PROGRESS` | Spalte waehrend der Umsetzung | `In Progress` |
| `GITHUB_STATUS_IN_REVIEW` | Spalte bei offenem PR | `In Review` |
| `GITHUB_STATUS_DONE` | Spalte nach dem Merge | `Done` |
| `GITHUB_STATUS_WONT_DO` | Spalte fuer verworfene Eintraege | `Won't do` |

Sind `GITHUB_PROJECT_OWNER` oder `GITHUB_PROJECT_NUMBER` leer, gibt es kein
Board: Schritt ueberspringen, in der Zusammenfassung "Board: nicht
konfiguriert" vermerken, **kein** Abbruch.

## Status setzen

Eingaben: Issue-URL (`gh issue view <nr> --repo <Ziel-Repo> --json url -q .url`)
und der Zielwert, etwa `"$GITHUB_STATUS_DONE"`.

```sh
O="$GITHUB_PROJECT_OWNER"; N="$GITHUB_PROJECT_NUMBER"
F="${GITHUB_PROJECT_STATUS_FIELD:-Status}"; V="<Zielwert>"; U="<Issue-URL>"

PID="$(gh project view "$N" --owner "$O" --format json --jq .id)"
FIELDS="$(gh project field-list "$N" --owner "$O" --format json)"
FID="$(printf '%s' "$FIELDS" | jq -r --arg f "$F" '.fields[] | select(.name == $f) | .id')"
OID="$(printf '%s' "$FIELDS" | jq -r --arg f "$F" --arg v "$V" \
  '.fields[] | select(.name == $f) | .options[]? | select(.name == $v) | .id')"
IID="$(gh project item-list "$N" --owner "$O" --limit 1000 --format json \
  | jq -r --arg u "$U" '.items[] | select(.content.url == $u) | .id')"
[ -n "$IID" ] || IID="$(gh project item-add "$N" --owner "$O" --url "$U" --format json --jq .id)"
if [ -n "$PID" ] && [ -n "$FID" ] && [ -n "$OID" ] && [ -n "$IID" ]; then
  gh project item-edit --id "$IID" --project-id "$PID" --field-id "$FID" --single-select-option-id "$OID"
else
  echo "Board: ID fehlt - PID='$PID' FID='$FID' OID='$OID' IID='$IID'"
fi
```

Fehlt das Issue auf dem Board, legt `item-add` es an. Vor `item-edit`
muessen **alle vier** IDs gesetzt sein - `PID`, `FID`, `OID`, `IID`. Ist eine
leer, `item-edit` nicht aufrufen, sondern den Fehler unten melden.

## Fehler

Ein Board-Fehler bricht den Befehl **nicht** ab - der eigentliche Schritt
(Plan, PR, Merge) ist dann schon erledigt. Nenne stattdessen in der
Zusammenfassung Ursache und Abhilfe:

| Fehlerbild | Ursache, Abhilfe |
|---|---|
| `PID` leer, `gh project view` scheitert | Token ohne `project` (Classic) bzw. Projects-Recht (fine-grained), siehe README *Token anlegen*; oder Owner/Nummer falsch |
| `FID` leer | Statusfeld heisst anders: `GITHUB_PROJECT_STATUS_FIELD` anpassen |
| `OID` leer | Spalte gibt es nicht: Wert in der `.env` genau wie auf dem Board schreiben, oder die Option im Status-Feld anlegen (README *Project-Board*) |
| `IID` leer, `item-add` scheitert | Issue liegt in einem Repository, das das Board nicht aufnehmen darf, oder fehlende Schreibrechte; Meldung von `gh` nennen |
