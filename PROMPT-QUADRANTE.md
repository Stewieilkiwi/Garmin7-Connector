# Mettere la glicemia sul tuo quadrante, con l'aiuto di Claude o ChatGPT

**Fai una foto al tuo quadrante e te lo copio.** Dì come vuoi vedere la glicemia, e l'assistente ti prepara un quadrante come il tuo con il numero dentro. Il numero arriva dall'app G7 Scout, senza telefono.

Prima serve l'app installata e funzionante: vedi [PROMPT-INSTALLAZIONE.md](PROMPT-INSTALLAZIONE.md).

1. Fai una foto nitida e dritta al quadrante che usi adesso.
2. Se lo sfondo è una tua immagine, cerca il file originale: dalla foto dell'orologio lo sfondo viene solo simile.
3. Apri Claude o ChatGPT, allega la foto e incolla tutto il testo qui sotto.

Il quadrante nuovo si aggiunge agli altri: quello che usi adesso resta sull'orologio e puoi tornare indietro quando vuoi.

```text
Ti allego la foto del quadrante del mio orologio Garmin. Creami un quadrante Connect IQ che gli assomigli il più possibile e che mostri anche la mia glicemia.

La glicemia la pubblica sull'orologio l'app G7 Scout. Il punto di partenza è la cartella quadrante-base di questo progetto:
https://github.com/Stewieilkiwi/Garmin7-Connector/tree/main/quadrante-base
Se non riesci ad aprire il link, dimmelo e ti carico io i file.

Come devi aiutarmi:
- Parlami in italiano e con parole semplici: non sono un programmatore. Un passo alla volta, e aspetta che ti dica com'è andata.
- Se puoi eseguire comandi sul mio computer, fai tu e chiedimi il permesso prima di installare programmi. Se non puoi, dammi i file interi e i comandi pronti da copiare.

Prima di scrivere codice, guarda la foto, elencami quello che vedi (ora, data, passi, battito, batteria, icone, colori) e chiedimi:
1. che modello di Garmin ho;
2. dove voglio la glicemia: al posto di quale dato, oppure in quale punto libero;
3. quanto grande: piccola come gli altri dati, media, o il numero più grande dello schermo;
4. se voglio la freccia della tendenza, e se sotto o di fianco al numero;
5. se voglio i colori: sempre uguale, oppure un colore diverso sotto e sopra due valori che ti dico io;
6. se c'è qualcosa della foto che voglio togliere;
7. che sfondo voglio: se deve essere identico, chiedimi il file dell'immagine originale. Se non ce l'ho, dimmi chiaramente che verrà solo simile.

Poi fammi vedere un disegno di come verrebbe e aspetta il mio sì. Solo dopo prepara i file.

Regole per il codice:
- Cambia soltanto Face.mc, e in manifest.xml il modello dell'orologio e l'id (uno nuovo, di 32 cifre esadecimali, che non cambi nelle versioni seguenti). Non riscrivere Glicemia.mc e Freccia.mc.
- La glicemia si prende solo così: Glucose.refresh() una volta all'inizio di onUpdate; Glucose.text() è il numero, oppure "--"; Glucose.current() è il valore in mg/dL, oppure null; Glucose.minutes() dice da quanti minuti; Glucose.trend() va da -2 (scende veloce) a 2 (sale veloce), oppure null.
- Non mostrare mai un numero fisso o vecchio: quando Glucose.text() dice "--", sullo schermo c'è "--".
- Ogni altro dato può mancare: controlla sempre null e scrivi "--".
- Il quadrante si ridisegna una volta al minuto: niente timer, animazioni, vibrazioni, internet, GPS, Bluetooth o lavoro in sottofondo. Servono solo i permessi ComplicationSubscriber e SensorHistory.
- Lo schermo è tondo: controlla che le scritte vicino al bordo non vengano tagliate. Usa le misure dello schermo del mio modello e i colori che ha davvero. Sugli schermi AMOLED tieni lo sfondo nero e, quando lo schermo va a riposo, mostra poche cose sottili e spostale un po' ogni minuto.
- Se la foto mostra un quadrante di un'altra persona o di un marchio, rifai la disposizione, non loghi, nomi o immagini.

Per compilarlo e metterlo sull'orologio:
1. Usa lo stesso Garmin Connect IQ SDK e la stessa chiave da sviluppatore dell'app G7 Scout. La chiave resta sul mio computer.
2. Compila con: monkeyc -f monkey.jungle -d MODELLO -o Quadrante.prg -y developer_key.der
3. Provalo prima nel simulatore e fammi vedere come viene. Lì la glicemia è "--": è giusto, l'app non c'è.
4. Fai il backup dell'orologio, come spiegato qui: https://github.com/Stewieilkiwi/Garmin7-Connector/blob/main/RIPRISTINO.md
5. Collega l'orologio con il cavo, copia Quadrante.prg nella cartella GARMIN/APPS, scollega e riavvia l'orologio.
6. Apri G7 Scout una volta e aspetta una lettura. Poi scegli il quadrante nuovo. Nei primi due minuti dopo l'accensione è normale vedere "--".

Se qualcosa va storto, o se il quadrante non mi piace più, segui RIPRISTINO.md allo stesso indirizzo.

Comincia guardando la foto e facendomi le domande.
```
