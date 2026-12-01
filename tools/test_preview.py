"""Optional browser smoke tests; requires Python Playwright and Chromium.
Uses mocked API responses; no actual network or Flutter runtime is involved.
"""
from pathlib import Path
import os
from playwright.sync_api import sync_playwright

preview = (Path(__file__).resolve().parents[1] / 'preview.html').read_text(encoding='utf-8')
with sync_playwright() as p:
    browser = p.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH', '/usr/bin/chromium'), args=['--no-sandbox'])
    page = browser.new_page(viewport={'width': 390, 'height': 844})
    errors = []
    page.on('pageerror', lambda error: errors.append(str(error)))
    # Browser navigation is restricted in the test environment. Load the local
    # markup directly and replace network/storage with deterministic test doubles.
    import json
    city = {'name':'Beirut','admin1':'Beyrouth','country':'Lebanon','latitude':33.89,'longitude':35.50}
    current = {'temperature_2m':27,'apparent_temperature':29,'relative_humidity_2m':82,'wind_speed_10m':11,
      'precipitation':0,'weather_code':0,'time':'2026-11-30T12:00'}
    def mount(data=None):
        page.goto('about:blank')
        setup = f"""<script>
        window.testStore = {json.dumps(data or {})};
        Object.defineProperty(window, 'localStorage', {{value: {{getItem:k=>window.testStore[k]??null, setItem:(k,v)=>window.testStore[k]=v}}}});
        window.apiFails = false;
        window.fetch = async (url) => {{
          if(window.apiFails) throw Error('Offline');
          const data = url.includes('geocoding-api') ? {json.dumps({'results':[city]})} : {json.dumps({'current':current})};
          return {{ok:true,json:async()=>data}};
        }};
        </script>"""
        page.set_content(preview.replace('<script>',setup+'<script>',1))
    def reload_preview():
        mount(page.evaluate('window.testStore'))
    mount()
    page.get_by_role('button', name='Search', exact=True).click()
    assert page.get_by_text('Enter at least 2 characters.').is_visible()
    page.get_by_role('button', name='Try sample weather (offline)').click()
    assert page.get_by_text('Sample weather — not live data.').is_visible()
    assert page.get_by_text('Beirut, Lebanon', exact=True).is_visible()
    assert page.get_by_text('12.0 °C', exact=True).is_visible()
    page.get_by_role('button', name='View outfit advice').click()
    assert page.get_by_text('Warm jacket', exact=True).is_visible()
    page.get_by_label('Warm jacket', exact=True).check()
    assert page.get_by_text('1 of 7 items ready').is_visible()
    page.get_by_role('button', name='Reset checklist').click()
    assert page.get_by_text('0 of 7 items ready').is_visible()
    page.get_by_role('button', name='Find suitable items in my wardrobe').click()
    for name, cat, score in [('Warm coat','Cold','5'), ('Linen shirt','Hot','3'), ('Shoes','All weather','4')]:
        page.get_by_role('button', name='+ Add clothing item').click()
        page.get_by_label('Item name').fill(name)
        page.get_by_label('Suitable weather').select_option(cat)
        page.get_by_label('Comfort rating', exact=True).select_option(score)
        page.get_by_role('button', name='Save', exact=True).click()
    assert page.get_by_text('2 of 3 items').is_visible()
    page.get_by_label('Minimum comfort rating').select_option('5')
    assert page.get_by_text('1 of 3 items').is_visible()
    assert page.get_by_text('Warm coat', exact=True).is_visible()
    page.get_by_label('Weather suitability').select_option('Hot')
    assert page.get_by_text('0 of 3 items').is_visible()
    reload_preview()
    page.get_by_role('button', name='Wardrobe').click()
    assert page.get_by_text('3 of 3 items').is_visible()
    page.get_by_role('button', name='Delete Shoes').click()
    assert page.get_by_text('2 of 2 items').is_visible()
    page.get_by_role('button', name='Home').click()
    page.get_by_label('City or location').fill('Beirut')
    page.get_by_role('button', name='Search', exact=True).click()
    page.get_by_role('button', name='Beirut, Beyrouth, Lebanon').click()
    assert page.get_by_text('27.0 °C', exact=True).is_visible()
    page.get_by_role('button', name='View outfit advice').click()
    assert page.get_by_text('Breathable fabric', exact=True).is_visible()
    assert page.get_by_text('Sunglasses', exact=True).is_visible()
    page.get_by_role('button', name='Weather', exact=True).click()
    page.evaluate('window.apiFails=true')
    page.get_by_role('button', name='Refresh weather').click()
    assert page.get_by_text('Saved weather — may be out of date.').is_visible()
    assert page.get_by_text('Update failed. Showing the last saved weather.').is_visible()
    reload_preview()
    page.get_by_role('button', name='Weather', exact=True).click()
    assert page.get_by_text('Saved weather — may be out of date.').is_visible()
    assert not errors, errors
    print('PASS: sample mode, search validation, checklist, wardrobe add/filter/delete/persistence, mocked weather API, and cache fallback.')
    browser.close()
