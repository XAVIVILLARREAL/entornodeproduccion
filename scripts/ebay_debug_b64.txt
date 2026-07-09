import os,time,json
from pathlib import Path
from playwright.sync_api import sync_playwright

EMAIL=os.environ.get("EBAY_EMAIL","javi.rios.acisum@gmail.com")
PASSWORD=os.environ.get("EBAY_PASSWORD","Produccion1520-")
DEBUG=Path("/app/debug")
DEBUG.mkdir(exist_ok=True)

def delay(min_d=2.0,max_d=6.0):
    time.sleep(time.uniform(min_d,max_d))

with sync_playwright() as p:
    browser=p.chromium.launch(headless=True,args=["--no-sandbox","--disable-dev-shm-usage"])
    ctx=browser.new_context(viewport={"width":1366,"height":768},user_agent="Mozilla/5.0")
    page=ctx.new_page()
    
    print("Login...")
    page.goto("https://www.ebay.com/signin",wait_until="domcontentloaded")
    delay(4,8)
    
    inp=page.locator("input[type='email']")
    if inp.count():
        inp.click()
        delay()
        for c in EMAIL:
            inp.type(c)
            time.sleep(0.1)
        delay()
        btn=page.locator("button:has-text('Continue')")
        if btn.count():btn.click()
        delay(4,8)
    
    pw=page.locator("input[type='password']")
    if pw.count():
        pw.click()
        delay()
        for c in PASSWORD:
            pw.type(c)
            time.sleep(0.15)
        delay()
        btn=page.locator("button:has-text('Sign in')")
        if btn.count():btn.click()
        delay(6,10)
    
    print("Navigating to history...")
    page.goto("https://www.ebay.com/order?filter=ALL&sort=-orderPlacedDate",wait_until="domcontentloaded")
    delay(8,12)
    
    page.screenshot(path=str(DEBUG/"historial.png"),full_page=True)
    print("Screenshot saved")
    
    with open(DEBUG/"historial.html","w",encoding="utf-8") as f:
        f.write(page.content())
    
    print("Testing selectors:")
    selectors=[
        "div[data-test-id^='order']","div.order-item",".order-card",
        "div[class*='order-item']","section[data-test-id='order-card']",
        "ul li","div[role='listitem']","article",".order",
        "div[itemtype*='Order']","[class*='order']","[data-test-id]"
    ]
    results=[]
    for s in selectors:
        try:
            cnt=page.locator(s).count()
            results.append({"s":s,"c":cnt})
            print(f"  {s}: {cnt}")
        except Exception as e:
            print(f"  {s}: ERROR")
    
    with open(DEBUG/"results.json","w") as f:
        json.dump(results,f)
    print("Done")
    browser.close()
