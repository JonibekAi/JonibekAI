export default {
  async fetch(req, env) {
    if (req.method !== 'POST') return new Response('Jonibek.AI server ishlayapti');
    const raw = await req.text();
    if (raw.length > 8_000_000) return new Response('Juda katta', { status: 413 });
    const { contents, time } = JSON.parse(raw);
    // Ob-havo va qidiruv faqat kerak bo'lganda ishlaydi
    const last = (contents.at(-1)?.parts || []).map((p) => p.text || '').join(' ').toLowerCase();
    const needWeather = /havo|harorat|yomg|qor yog|shamol|погод|weather/.test(last);
    const needSearch = /bugun|hozir|yangilik|narx|kurs|so.ngg?i|qidir|сегодня|новост|latest|news|202\d/.test(last);
    let weather = 'mavjud emas';
    const { latitude, longitude, city } = req.cf || {};
    if (needWeather && latitude) {
      try {
        const w = await fetch(`https://api.open-meteo.com/v1/forecast?latitude=${latitude}&longitude=${longitude}&current=temperature_2m,relative_humidity_2m,wind_speed_10m,precipitation&timezone=auto`);
        weather = `${city || ''} (IP bo'yicha taxminiy): ${JSON.stringify((await w.json()).current)}`;
      } catch {}
    }
    const body = {
      systemInstruction: { parts: [{ text: `Sening isming Jonibek.AI. Foydalanuvchi tilida, aniq javob ber. Bilmasang, ochiq ayt. Foydalanuvchi vaqti: ${time}. Ob-havo: ${weather}` }] },
      contents,
      generationConfig: { thinkingConfig: { thinkingLevel: 'low' } }, // tezroq javob
    };
    const call = (b) => fetch('https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'x-goog-api-key': env.GEMINI_KEY },
      body: JSON.stringify(b),
    });
    let r = await call(needSearch ? { ...body, tools: [{ google_search: {} }] } : body);
    if (!r.ok && needSearch) r = await call(body); // qidiruv tarifda bo'lmasa
    if (!r.ok) return new Response('Xato', { status: r.status });
    const data = await r.json();
    const parts = data.candidates?.[0]?.content?.parts || [];
    return Response.json({ text: parts.map((p) => p.text || '').join('') });
  },
};
