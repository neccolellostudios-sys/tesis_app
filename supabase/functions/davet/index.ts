import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

Deno.serve(async (req) => {
  // CORS Headers
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  }

  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const url = new URL(req.url)
    const paths = url.pathname.split('/').filter(Boolean)
    const davetId = paths[paths.length - 1]

    if (!davetId || davetId === 'davet') {
      return new Response('Geçersiz Davetiye Kodu', {
        status: 400,
        headers: { ...corsHeaders, 'content-type': 'text/plain; charset=UTF-8' }
      })
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? ''
    const supabase = createClient(supabaseUrl, supabaseAnonKey)

    // Fetch misafir_davetleri record
    const { data: davet, error } = await supabase
      .from('misafir_davetleri')
      .select('*')
      .eq('id', davetId)
      .maybeSingle()

    if (error) {
      console.error('Database error:', error)
      return new Response('Davetiye sorgulanırken veritabanı hatası oluştu.', {
        status: 500,
        headers: { ...corsHeaders, 'content-type': 'text/plain; charset=UTF-8' }
      })
    }

    if (!davet) {
      return new Response('Davetiye bulunamadı.', {
        status: 404,
        headers: { ...corsHeaders, 'content-type': 'text/plain; charset=UTF-8' }
      })
    }

    // Try to get inviter's ad/soyad if davet_eden_ad is null
    let davetEdenAd = davet.davet_eden_ad
    const inviterId = davet.davet_eden_id || davet.davet_eden_uye_id
    if (!davetEdenAd && inviterId) {
      const { data: profil } = await supabase
        .from('kullanicilar')
        .select('ad, soyad')
        .eq('id', inviterId)
        .maybeSingle()
      if (profil) {
        davetEdenAd = `${profil.ad ?? ''} ${profil.soyad ?? ''}`.trim()
      }
    }

    // Parse legacy and new format notes
    // Format [Saat: HH:MM - HH:MM] Kullanici Notu
    let saatAraligi = 'Tüm Gün'
    let kullaniciNotu = davet.not || ''
    if (kullaniciNotu) {
      const regex = /^\[Saat:\s*(\d{2}:\d{2})\s*-\s*(\d{2}:\d{2})\]\s*([\s\S]*)$/
      const match = kullaniciNotu.match(regex)
      if (match) {
        saatAraligi = `${match[1]} - ${match[2]}`
        kullaniciNotu = match[3].trim()
      }
    }

    const tarih = davet.gelis_tarihi
      ? new Date(davet.gelis_tarihi).toLocaleDateString('tr-TR', {
          year: 'numeric',
          month: 'long',
          day: 'numeric',
          weekday: 'long'
        })
      : 'Belirtilmemiş'

    const misafirAdSoyad = `${davet.misafir_ad ?? ''} ${davet.misafir_soyad ?? ''}`.trim()
    const plaka = davet.plaka || 'Belirtilmemiş'
    const durum = davet.durum || 'bekliyor'

    // Generate QR Code URL using qrserver.com
    const qrCodeUrl = `https://api.qrserver.com/v1/create-qr-code/?size=250x250&data=${encodeURIComponent(davetId)}`

    // Generate status class and label
    let statusLabel = 'Bekliyor'
    let statusClass = 'status-bekliyor'
    if (durum === 'geldi') {
      statusLabel = 'Giriş Yapıldı'
      statusClass = 'status-geldi'
    } else if (durum === 'iptal') {
      statusLabel = 'İptal Edildi'
      statusClass = 'status-iptal'
    }

    const html = `
<!DOCTYPE html>
<html lang="tr">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Tesis Giriş Davetiyesi</title>
  <style>
    :root {
      --primary: #1e293b;
      --secondary: #6366f1;
      --background: #f8fafc;
      --card-bg: #ffffff;
      --text-main: #0f172a;
      --text-muted: #64748b;
      --border: #e2e8f0;
    }
    * {
      box-sizing: border-box;
      margin: 0;
      padding: 0;
    }
    body {
      font-family: 'Inter', -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background-color: var(--background);
      color: var(--text-main);
      display: flex;
      justify-content: center;
      align-items: center;
      min-height: 100vh;
      padding: 20px;
    }
    .card {
      background: var(--card-bg);
      border-radius: 28px;
      box-shadow: 0 20px 25px -5px rgba(0, 0, 0, 0.05), 0 10px 10px -5px rgba(0, 0, 0, 0.04);
      border: 1px solid var(--border);
      max-width: 440px;
      width: 100%;
      padding: 32px;
      text-align: center;
      position: relative;
      overflow: hidden;
    }
    .card::before {
      content: '';
      position: absolute;
      top: 0;
      left: 0;
      right: 0;
      height: 8px;
      background: linear-gradient(90deg, #6366f1, #3b82f6);
    }
    .header {
      font-size: 22px;
      font-weight: 800;
      color: var(--primary);
      margin-bottom: 6px;
      letter-spacing: -0.5px;
    }
    .subtitle {
      font-size: 13px;
      color: var(--text-muted);
      margin-bottom: 28px;
    }
    .qr-box {
      background: #f1f5f9;
      padding: 16px;
      border-radius: 20px;
      display: inline-block;
      margin-bottom: 28px;
      box-shadow: inset 0 2px 4px 0 rgba(0, 0, 0, 0.06);
    }
    .qr-image {
      display: block;
      width: 220px;
      height: 220px;
      border-radius: 10px;
    }
    .info-list {
      text-align: left;
      margin-bottom: 24px;
    }
    .info-item {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding: 14px 0;
      border-bottom: 1px dashed var(--border);
    }
    .info-item:last-child {
      border-bottom: none;
    }
    .info-label {
      font-size: 14px;
      color: var(--text-muted);
      font-weight: 500;
    }
    .info-value {
      font-size: 14px;
      color: var(--text-main);
      font-weight: 700;
    }
    .note-box {
      background: #f8fafc;
      border: 1px solid var(--border);
      border-radius: 12px;
      padding: 12px 16px;
      font-size: 13px;
      text-align: left;
      margin-bottom: 24px;
      color: #475569;
    }
    .note-title {
      font-weight: 700;
      font-size: 11px;
      text-transform: uppercase;
      color: var(--text-muted);
      margin-bottom: 4px;
      letter-spacing: 0.5px;
    }
    .status-badge {
      display: inline-block;
      padding: 8px 18px;
      border-radius: 30px;
      font-size: 12px;
      font-weight: 800;
      letter-spacing: 0.5px;
      text-transform: uppercase;
      box-shadow: 0 2px 4px 0 rgba(0,0,0,0.02);
    }
    .status-bekliyor {
      background-color: #e0f2fe;
      color: #0369a1;
    }
    .status-geldi {
      background-color: #dcfce7;
      color: #15803d;
    }
    .status-iptal {
      background-color: #fee2e2;
      color: #b91c1c;
    }
  </style>
</head>
<body>
  <div class="card">
    <div class="header">Giriş Davetiyesi</div>
    <div class="subtitle">Tesis Giriş Kapılarında QR Kodu Okutunuz</div>
    
    <div class="qr-box">
      <img class="qr-image" src="${qrCodeUrl}" alt="Davetiye QR Kod">
    </div>

    <div class="info-list">
      <div class="info-item">
        <span class="info-label">Misafir</span>
        <span class="info-value">${misafirAdSoyad}</span>
      </div>
      <div class="info-item">
        <span class="info-label">Plaka</span>
        <span class="info-value">${plaka}</span>
      </div>
      <div class="info-item">
        <span class="info-label">Ziyaret Tarihi</span>
        <span class="info-value">${tarih}</span>
      </div>
      <div class="info-item">
        <span class="info-label">Saat Aralığı</span>
        <span class="info-value">${saatAraligi}</span>
      </div>
      <div class="info-item">
        <span class="info-label">Davet Eden</span>
        <span class="info-value">${davetEdenAd || 'Belirtilmemiş'}</span>
      </div>
    </div>

    ${kullaniciNotu ? `
    <div class="note-box">
      <div class="note-title">Ziyaretçi Notu</div>
      <div>${kullaniciNotu}</div>
    </div>
    ` : ''}

    <div class="status-badge ${statusClass}">${statusLabel}</div>
  </div>
</body>
</html>
`

    return new Response(html, {
      headers: {
        ...corsHeaders,
        'content-type': 'text/html; charset=UTF-8',
      },
    })
  } catch (err) {
    console.error('Serve error:', err)
    return new Response('Sunucuda beklenmeyen bir hata oluştu.', {
      status: 500,
      headers: { 'content-type': 'text/plain; charset=UTF-8' }
    })
  }
})
