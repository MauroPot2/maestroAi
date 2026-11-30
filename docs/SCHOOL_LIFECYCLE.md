# Ciclo scolastico

La home è indipendente da anno e classe. Il docente crea anni, istituti, classi e iscrizioni quando necessario. Modello target: school_years, schools, class_groups, school_classes, students, enrollments, subjects, class_subjects, teaching_periods, rubrics, rubric_versions, evaluations, evidence, year_transitions.

Le valutazioni devono riferirsi all'iscrizione annuale e al periodo, non alla sola identità dell'alunno. La classe annuale resta distinta dal gruppo seguito nel tempo. Nessuna duplicazione automatica dell'identità. Trasferimenti e permanenze sono scelte esplicite.

A fine anno proporre una procedura guidata: verifica esiti già decisi dal docente, anteprima, backup, conferma, transazione atomica e protezione dello storico. Nessun automatismo di ammissione. Dopo la quinta archiviare il percorso; storico in sola lettura salvo riapertura esplicita e tracciata. Conservazione limitata secondo indicazioni dell'istituto.

Alpha 4 implementa solo navigazione e consultazione fixture. Migrazione e transizioni nelle alpha successive.
