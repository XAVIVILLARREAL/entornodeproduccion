import time, requests, schedule
from datetime import datetime
from playwright.sync_api import sync_playwright

SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"
USUARIO = "javi.rios.acisum@gmail.com"
PASSWORD = "Javier2019"

def log(m): print(datetime.now().strftime("%Y-%m-%d %H:%M:%S") + " " + m, flush=True)

def sb_hdr(): return {"apikey": SUPABASE_KEY, "Authorization": "Bearer " + SUPABASE_KEY, "Content-Type": "application/json"}

def upsert(d): return requests.post(SUPABASE_URL + "/rest/v1/estafeta_mirror", headers=sb_hdr(), json=d)

def scrape():
  log("v2 SUPABASE DIRECTO")
  try:
    with sync_playwright() as p:
      b = p.chromium.launch(headless=True, args=["--no-sandbox"])
      pg = b.new_page()
      pg.goto(URL_LOGIN, timeout=60000)
      pg.fill("input[type=password]", PASSWORD)
      for i in pg.query_selector_all("input[type=text]"):
        if i.is_visible(): i.fill(USUARIO); break
      pg.click("input[type=submit]")
      pg.goto(URL_TABLA, timeout=60000, wait_until="networkidle")
      rows = pg.query_selector_all("table tr")
      data = []
      for r in rows:
        c = r.query_selector_all("td")
        if len(c) > 5: 
          celda5 = c[5].inner_text().strip().replace("\n", " ")
          data.append([c[0].inner_text().strip(), c[1].inner_text().strip(), c[2].inner_text().strip(), c[3].inner_text().strip(), c[4].inner_text().strip(), celda5])
      b.close()
    if not data: log("No data"); return
    log(str(len(data)) + " packages")
    for d in data:
      p = {"guia_usa": d[1], "no_paquete": d[0], "guia_estafeta": d[2], "destinatario": d[3], "precio": d[4], "estatus": d[5], "fuente": "v2_SUPABASE"}
      r = upsert(p)
      log(str(r.status_code) + " " + d[1])
    log("DONE")
  except Exception as e: log(str(e))

if __name__ == "__main__":
  log("Nexus v2")
  for h in ["08:00", "10:00", "12:00", "14:00", "16:00", "18:00"]:
    schedule.every().day.at(h).do(scrape)
  scrape()
  while True: schedule.run_pending(); time.sleep(60)