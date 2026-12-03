# Requisiti MVP

Maestro AI è un workspace didattico locale per docenti della primaria, non un registro elettronico ufficiale.

## Valutazioni
- Nota MIM 2867 del 23 gennaio 2025 e OM 3/2025: sei giudizi sintetici per disciplina nella valutazione periodica/finale.
- Distinguere evidenze in itinere (modalità configurabili secondo PTOF) e giudizi periodici/finali per disciplina.
- Prospetti versionati per disciplina e anno di corso, confermati dal docente; conservare i riferimenti storici.
- Nessuna media numerica implicita, nessuna attribuzione automatica del giudizio.
- Periodi configurabili dall'istituto. Comportamento, giudizio globale e religione/alternativa separati.
- Acquisire Allegato A integrale e criteri di istituto prima di abilitare rubriche ufficiali.

## Didattica
- Classi 1–5, schede, verifiche, soluzioni, editor, PDF e stampa.
- Ollama solo su loopback, modelli locali e nessun nominativo nei prompt.
- Calcoli matematici deterministici; revisione docente obbligatoria.
- Archivio, lezioni, giochi e programmazione.

## Sicurezza
- Nessun dato reale nelle fixture, log, repository o prompt.
- Prima dell'uso reale: storage cifrato verificato su Windows/macOS, gestione chiavi, blocco accesso, backup cifrati e test ripristino.
- Verificare autorizzazione dell'istituto e tempi di conservazione.
- Nessuna telemetria o cloud; funzionamento senza Ollama per i moduli non AI.

## Flusso desktop e ciclo scolastico
Vedi [ciclo scolastico](SCHOOL_LIFECYCLE.md) e [limiti assistente locale](LOCAL_AI.md).
