# Campo dati «G7 Glicemia»

Mostra la glicemia dentro le schermate normali delle attività Garmin: corsa, bici, camminata e così via.

- **Verde** sotto 80, **bianco** nella norma, **giallo** sopra 180, in mg/dL. I due limiti si cambiano dalle impostazioni del campo, sull'orologio.
- Sotto il numero c'è la freccia della tendenza.
- Salva la glicemia nell'attività. Con un passo in più Garmin Connect ne disegna il grafico: vedi sotto.
- Dopo 15 minuti senza letture il numero diventa grigio e barrato, con scritto quanti minuti ha. Dopo un'ora sparisce.

Il campo **non usa il Bluetooth**. Il numero arriva dall'app, che legge il sensore ogni 5 minuti anche da chiusa. Quindi prima serve l'app installata e funzionante: vedi [PROMPT-INSTALLAZIONE.md](../PROMPT-INSTALLAZIONE.md).

## È un'opzione: che cosa si fa

Il programma di Garmin per creare le app (SDK) non lascia leggere ai campi dati il numero di un'altra app. Per averlo si aggiunge **una riga** in una **copia** dell'SDK, sul proprio computer. L'orologio e l'SDK originale non si modificano.

Prima di scegliere:
- La [licenza di Garmin](https://developer.garmin.com/downloads/connect-iq/sdks/agreement.html) vieta di modificare l'SDK (punto I.b). La scelta è tua.
- Un aggiornamento di Garmin può farlo smettere di funzionare.
- Per il pubblico non si può mettere sul negozio Connect IQ. Per il grafico in Garmin Connect serve caricarlo come beta privata: vedi sotto.

L'app e i quadranti non ne hanno bisogno: si creano con l'SDK originale.

## La riga da aggiungere

1. Copia tutta la cartella dell'SDK e chiama la copia `sdk-campo`.
2. Nella copia apri `bin/projectInfo.xml` con un editor di testo e cerca `<permissionMap appType="datafield">`.
3. La riga dopo è `<permissions>`. Subito sotto aggiungi questa, poi salva:

```xml
<permission id="ComplicationSubscriber" />
```

## Metterlo sull'orologio

1. Compila con il `monkeyc` della copia e la stessa chiave dell'app: `sdk-campo/bin/monkeyc -f monkey.jungle -d MODELLO -o G7Glicemia.prg -y developer_key.der`
2. Fai il backup, poi copia `G7Glicemia.prg` in `GARMIN/APPS` con il cavo e scollega l'orologio.
3. Apri l'app una volta, aspetta una lettura e chiudila.
4. Sull'orologio apri le impostazioni dell'attività, poi le schermate dati. Scegli il campo da cambiare e prendi «G7 Glicemia» tra i campi Connect IQ.

## Il grafico della glicemia in Garmin Connect

Il campo salva la glicemia nel file dell'attività. Garmin Connect però disegna il grafico solo se il campo arriva sull'orologio dal negozio Connect IQ. Basta una versione **beta**, che vedi solo tu. Se copi il campo con il cavo, il numero sull'orologio funziona, ma il grafico non compare.

Non serve nessun server: il numero va dal sensore all'app e dall'app al campo, tutto sull'orologio. Il telefono serve solo per installare il campo e per mandare l'attività a Garmin Connect, come sempre.

Prima di scegliere: il campo si crea con la copia modificata dell'SDK, che la licenza di Garmin vieta. Garmin può rifiutarlo, toglierlo o limitare il tuo accesso da sviluppatore.

1. Metti un codice tuo in `manifest.xml`, al posto di quello dopo `application id=`: 32 caratteri, numeri e lettere da `a` a `f`. Ogni persona deve avere il suo.
2. In `manifest.xml` lascia solo il tuo modello di orologio.
3. Crea il pacchetto: `sdk-campo/bin/monkeyc -e -r -f monkey.jungle -o G7Glicemia.iq -y developer_key.der`
4. Entra nell'[area sviluppatori di Garmin](https://apps.garmin.com/developer) con il tuo account, carica il pacchetto e scegli **Beta**. Garmin chiede anche una descrizione, un'immagine di 500 x 500 punti e una foto dello schermo. Dopo il caricamento può volerci un quarto d'ora prima di poterlo scaricare.
5. Apri la pagina del campo dal telefono, con l'app Connect IQ, e installalo da lì. Se avevi già copiato il campo con il cavo, togli quello vecchio dalle schermate.
6. Mettilo in una schermata dell'attività e aspetta che compaia il numero. Fai l'attività, salvala e sincronizza.
7. In Garmin Connect apri l'attività, poi **Grafici**: in fondo c'è «Glicemia».

Il sensore misura ogni 5 minuti. Nel grafico i punti in mezzo sono calcolati, in linea retta da una misura all'altra, e la linea è indietro di circa 5 minuti. Il numero sull'orologio è sempre l'ultima misura vera.

Un'attività accetta al massimo due campi Connect IQ.

## Che cosa scrive

| Scritta | Che cosa vuol dire |
|---|---|
| `attendo` | Sta aspettando il primo numero. Può volerci qualche minuto, di più se l'orologio è appena stato acceso |
| `apri G7` | L'app non ha un numero valido: aprila una volta |
| `--` | Il servizio dell'orologio non risponde |

## Che cosa è stato provato

Lo stesso campo, con un altro codice app, è stato usato in attività vere su un fēnix 7 Solar: il numero si aggiorna da solo e, installato come beta privata, il grafico compare in Garmin Connect (29 dicembre 2026). Sugli altri modelli dell'elenco si compila, ma non è mai stato provato al polso.

Per toglierlo: [RIPRISTINO.md](../RIPRISTINO.md). La cartella `sdk-campo` si può cancellare quando vuoi.
