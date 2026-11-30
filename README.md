# German Learning App

Aplicação pessoal e offline em Flutter para praticar vocabulário de alemão (`DE → EN`). Sem contas, sem servidores e sem sincronização — todos os dados ficam guardados localmente no dispositivo.

## Funcionalidades

- **Vocabulário (`DE → EN`):** adicionar, pesquisar, editar e apagar palavras ou expressões em alemão com tradução em inglês.
- **Pack inicial B1 (250 entradas):** na primeira abertura (ou ao atualizar de uma versão sem seed), a app carrega automaticamente 250 palavras e expressões úteis de nível CEFR B1 com traduções em inglês distintas. As entradas que já tenhas adicionado nunca são apagadas nem sobrescritas, e podes editar ou apagar qualquer entrada do pack.
- **Quiz diário:** escolhe até 5 entradas aleatórias da base de dados local; cada pergunta mostra 4 opções em inglês (1 correta + 3 erradas retiradas de outras entradas da tua lista). Requer pelo menos 4 entradas com traduções distintas.
- **Prática de escrita:** mostra até 5 palavras/expressões aleatórias (com opção para revelar ou esconder as traduções) e um campo de texto livre sem validação nem avaliação pela app. O rascunho é guardado automaticamente.
- **Armazenamento local (SQLite):** usa `sqflite` em Android e `sqflite_common_ffi` em Linux desktop. Os dados ficam apenas no dispositivo onde a app está instalada (não são partilhados entre Android e Linux).

## Como correr

Pré-requisito: Flutter SDK instalado (testado com Flutter 3.29.3 / Dart 3.7.2).

### Android

1. Confirmar licenças e dispositivo/emulador ligado:
   ```bash
   flutter doctor --android-licenses
   flutter devices
   ```
2. Correr diretamente no telemóvel/emulador:
   ```bash
   ANDROID_HOME="$HOME/Android/Sdk" ANDROID_SDK_ROOT="$HOME/Android/Sdk" flutter run -d android
   ```
3. Ou gerar o APK de debug e instalar no telemóvel:
   ```bash
   ANDROID_HOME="$HOME/Android/Sdk" ANDROID_SDK_ROOT="$HOME/Android/Sdk" flutter build apk --debug
   adb install -r build/app/outputs/flutter-apk/app-debug.apk
   ```
   *(A variável `ANDROID_HOME="$HOME/Android/Sdk"` evita usar um SDK incompleto em `/opt/android-sdk` caso esteja definido no ambiente.)*

### Linux desktop

```bash
flutter run -d linux
```

## Atualizar a app e fazer Hot Restart

- **Durante `flutter run`:** após alterações que envolvam inicialização da app ou da base de dados (como o seed B1), faz **Hot Restart** premindo `R` no terminal (ou reinicia a app). Um Hot Reload simples (`r`) não volta a executar `main()` nem `AppDatabase.open()`.
- **Com APK instalado em Android:** usa `adb install -r build/app/outputs/flutter-apk/app-debug.apk` para atualizar por cima sem perder os teus dados. Só precisas de limpar os dados da app ou reinstalar do zero se quiseres repor o pack inicial de 250 entradas.

## Verificação (análise e testes)

```bash
flutter analyze
flutter test
```
