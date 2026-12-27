# Quadrante «Petali», per il vívoactive 5

![Il quadrante nel simulatore, con numeri di esempio](anteprima.png)

Ore e minuti al centro, data a sinistra e quattro cerchi uguali a destra: minuti di attività, passi, calorie e glicemia con la freccia. Lo sfondo è disegnato apposta per questo progetto.

**Tenendo premuto** un cerchio si apre la sua schermata Garmin. La data apre il calendario, la glicemia apre l'app.

Per vedere la glicemia serve prima l'app installata e funzionante: vedi [PROMPT-INSTALLAZIONE.md](../PROMPT-INSTALLAZIONE.md).

Per compilarlo: `monkeyc -f monkey.jungle -d vivoactive5 -o Petali.prg -y developer_key.der`

È stato provato solo nel simulatore Garmin, mai su un orologio vero. Vuoi invece un quadrante come il tuo? Fagli una foto e segui [PROMPT-QUADRANTE.md](../PROMPT-QUADRANTE.md).
