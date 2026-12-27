1) lib/main.dart ni yangi main.dart bilan almashtiring.

2) pubspec.yaml, dependencies: ostiga:
  shared_preferences: ^2.3.0
  flutter_markdown_plus: ^1.0.7
  speech_to_text: ^7.0.0
  flutter_tts: ^4.0.0

3) Omborda android papkasi BOR bo'lsa,
android/app/src/main/AndroidManifest.xml da <application dan OLDIN:

<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<queries>
  <intent><action android:name="android.speech.RecognitionService"/></intent>
  <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>
</queries>

4) android papkasi YO'Q bo'lsa (yig'ishda yaratilsa),
workflow'da "flutter build apk" dan oldin shu qadamni qo'shing
(bo'sh joylarni boshqa qadamlarga moslang):

      - name: Ruxsatlar
        run: |
          sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/><uses-permission android:name="android.permission.RECORD_AUDIO"/><queries><intent><action android:name="android.speech.RecognitionService"/></intent><intent><action android:name="android.intent.action.TTS_SERVICE"/></intent></queries><application|' android/app/src/main/AndroidManifest.xml
