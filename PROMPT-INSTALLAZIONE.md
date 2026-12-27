# Installare l'app con l'aiuto di Claude o ChatGPT

Questa app legge il Dexcom G7 direttamente sull'orologio Garmin, senza passare dal telefono. Serve un computer.

Copia tutto il testo qui sotto e incollalo in Claude o ChatGPT: ti guida un passo alla volta.

Se qualcosa va storto, o per fare e recuperare il backup: [RIPRISTINO.md](RIPRISTINO.md).

```text
Aiutami a installare sul mio orologio Garmin un'app sperimentale che legge il sensore Dexcom G7 via Bluetooth, direttamente dall'orologio.

Il codice è pubblico, usa questo ramo:
https://github.com/Stewieilkiwi/Garmin7-Connector/tree/fenix7-direct-g7
In formato zip:
https://github.com/Stewieilkiwi/Garmin7-Connector/archive/refs/heads/fenix7-direct-g7.zip

Se il mio orologio ha lo schermo touch ma non ha i tasti SU e GIÙ (per esempio il vívoactive 5), usa invece questo ramo, dove il codice si scrive su un tastierino:
https://github.com/Stewieilkiwi/Garmin7-Connector/tree/touch-watches
In formato zip:
https://github.com/Stewieilkiwi/Garmin7-Connector/archive/refs/heads/touch-watches.zip

Come devi aiutarmi:
- Parlami in italiano e con parole semplici: non sono un programmatore. Un passo alla volta, e aspetta che ti dica com'è andata.
- Prima di tutto leggi README.md e BUILDING.md del progetto. Se non riesci ad aprire i link, dimmelo e ti carico io lo zip.
- Se puoi eseguire comandi sul mio computer, fai tu e chiedimi il permesso prima di installare programmi. Se non puoi, dammi i comandi pronti da copiare.

All'inizio chiedimi:
1. che modello di Garmin ho, e controlla che sia nell'elenco di manifest.xml;
2. se uso Windows, Mac o Linux.

Poi i passaggi sono questi:
1. Installare Python 3.10 o più recente, Java e il Garmin Connect IQ SDK, con il mio modello di orologio.
2. Creare la mia chiave da sviluppatore Garmin. Resta sul mio computer: non va pubblicata né mandata a nessuno.
3. Scaricare il codice, installare tools/requirements-keks-inspector.txt e lanciare tools/embed_g7_keks_qr.py, come spiegato in BUILDING.md.
4. Compilare con monkeyc per il mio modello e ottenere il file .prg.
5. Fare il backup dell'orologio, dall'orologio e sul computer, come spiegato qui:
   https://github.com/Stewieilkiwi/Garmin7-Connector/blob/main/RIPRISTINO.md
   Non andare avanti finché non ti confermo che il backup c'è.
6. Collegare l'orologio con il cavo e copiare il file .prg nella cartella GARMIN/APPS. Poi scollegarlo.
7. Aprire l'app sull'orologio e inserire lì il codice di 4 cifre del mio sensore. Il codice va scritto solo sull'orologio, non in questa chat.

Da sapere:
- È sperimentale: ha funzionato su un solo orologio, un fēnix 7 Solar, con una versione quasi uguale a questa. La versione pubblicata si compila e supera i controlli, ma non è ancora stata provata su un orologio. Sugli altri modelli può non funzionare.
- La versione col tastierino è stata provata solo nel simulatore Garmin, mai con un sensore vero.
- L'orologio usa un posto separato da quello del telefono, quindi l'app Dexcom può restare in uso. Lascia l'impostazione "Watch as Watch".
- Il primo abbinamento può richiedere diversi minuti e più di un tentativo. Se compare una richiesta di connessione, va accettata.
- Se l'app non trova più il sensore, spegni e riaccendi l'orologio, poi riapri l'app.
- Non cambiare il codice che riguarda il collegamento con il sensore e non aggiungere comandi che avviano o fermano il sensore.
- Se qualcosa va storto, chiedimi che cosa c'è scritto sullo schermo e aiutami a leggere il registro dell'app, togliendo prima i dati personali. Per tornare indietro o recuperare il backup segui RIPRISTINO.md, dal rimedio più leggero al più pesante, e chiedimi conferma prima di cancellare qualcosa.

Comincia dalle due domande.
```
