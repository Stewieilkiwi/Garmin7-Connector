# Campo dati «G7 Glicemia»

Mostra la glicemia dentro le schermate normali delle attività Garmin: corsa, bici, camminata e così via.

- **Verde** sotto 80, **bianco** nella norma, **giallo** sopra 180, in mg/dL. I due limiti si cambiano dalle impostazioni del campo, sull'orologio.
- Sotto il numero c'è la freccia della tendenza.
- Dopo 15 minuti senza letture il numero diventa grigio e barrato, con scritto quanti minuti ha. Dopo un'ora sparisce.

Il campo **non usa il Bluetooth**. Il numero arriva dall'app, che legge il sensore ogni 5 minuti anche da chiusa. Quindi prima serve l'app installata e funzionante: vedi [PROMPT-INSTALLAZIONE.md](../PROMPT-INSTALLAZIONE.md).

## È un'opzione: che cosa si fa

Il programma di Garmin per creare le app (SDK) non lascia leggere ai campi dati il numero di un'altra app. Per averlo si aggiunge **una riga** in una **copia** dell'SDK, sul proprio computer. L'orologio e l'SDK originale non si modificano.

Prima di scegliere:
- La [licenza di Garmin](https://developer.garmin.com/downloads/connect-iq/sdks/agreement.html) vieta di modificare l'SDK (punto I.b). La scelta è tua.
- Un aggiornamento di Garmin può farlo smettere di funzionare.
- Non si può mettere sul negozio Connect IQ.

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

## Che cosa scrive

| Scritta | Che cosa vuol dire |
|---|---|
| `attendo` | Sta aspettando il primo numero. Può volerci qualche minuto, di più se l'orologio è appena stato acceso |
| `apri G7` | L'app non ha un numero valido: aprila una volta |
| `--` | Il servizio dell'orologio non risponde |

## Che cosa è stato provato

Lo stesso funzionamento è stato usato in attività vere su un fēnix 7 Solar, con il numero che si aggiorna da solo. Questa versione è stata provata nel simulatore Garmin. Sugli altri modelli dell'elenco si compila, ma non è mai stata provata al polso.

Per toglierlo: [RIPRISTINO.md](../RIPRISTINO.md). La cartella `sdk-campo` si può cancellare quando vuoi.
