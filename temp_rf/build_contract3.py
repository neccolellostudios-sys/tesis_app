with open('lib/screens/vale_ana_sayfa.dart', 'r', encoding='utf-8') as f:
    vale_content = f.read()

contract_text = f"""GOAL: Rearrange layout and integrate record package for push-to-talk voice recording in vale_ana_sayfa.dart.

SPEC:
1. Replace `speech_to_text` usage with the `record` package in `lib/screens/vale_ana_sayfa.dart`.
2. Rearrange the layout of `ValeAnaSayfa` to split the screen into two parts:
   - UPPER PART (45% of the screen height):
     - Display a small header: "Tesis Vale Sistemi" (remove the large P icon and the long description text).
     - Display the license plate input field (wide).
     - Display "Plaka Sorgula" button.
     - Display "İhlal Bildir" button.
     - Display "QR Kod Tara" button (if supported).
     - Display the query result card (`_sorguSonucu` card) if a search result exists.
   - LOWER PART (55% of the screen height):
     - Display a large, round, prominent "BAS-KONUŞ" (push-to-talk) button (mic icon, at least 120x120px). When held down (onTapDown), it starts recording audio. When released (onTapUp / onTapCancel), it stops recording.
     - Below it, display a wide text area (so user can type queries manually) and a "Gönder" button to send the typed text query.
3. Voice Recording Webhook Integration:
   - When the user stops recording, upload the recorded audio file as `multipart/form-data` to POST `https://3li7zew7.rpcld.com/webhook/vale-sorgu`.
   - File field name in multipart request: `"data"`.
   - Additional text field: `"tip"` with value `"sorgu"`.
   - Display the webhook response in a Turkish alert dialog.
4. Text Query Integration:
   - When the user types in the wide text area and clicks "Gönder", send a POST to `https://3li7zew7.rpcld.com/webhook/vale-sorgu` with JSON body `{{"tip": "sorgu", "plaka": "<text>"}}` and show the response in a dialog.
5. Retain all other existing functions (such as QrVerificationHelper, _girisKaydet, state variables, imports except speech_to_text, etc.).
6. Clean up resources properly (AudioRecorder, controllers) in `dispose()`.

KEY PATHS:
- `lib/screens/vale_ana_sayfa.dart`

CONSTRAINTS:
- IMPORTANT: Do NOT execute any external shell commands (such as powershell, cmd, flutter, rg, git, etc.) because subprocess shell execution is blocked by the environment policy.
- Use your file editing capability to modify the files directly.
- The file contents of the target are provided below. Read it and modify it.
- Do not run analysis or test commands yourself. We will run the tests and check the results.

PROOF:
- Report the changes and file modifications made.

FILE CONTENT: `lib/screens/vale_ana_sayfa.dart`
```dart
{vale_content}
```
"""

with open('temp_rf/contract.md', 'w', encoding='utf-8') as f:
    f.write(contract_text)
print("Contract built successfully.")
