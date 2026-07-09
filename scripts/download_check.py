import urllib.request

# Try to find taller-6 and taller-7 with different extensions
# Original URLs that failed: 6.jpg and 7.jpg
for num in ['6', '7']:
    for ext in ['.jpg', '.jpeg', '.png', '.JPG', '.JPEG', '.PNG']:
        url = f'https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/{num}{ext}'
        try:
            urllib.request.urlretrieve(url, f'temp_images/taller-{num}{ext}')
            print(f'OK: taller-{num}{ext}')
        except Exception as e:
            print(f'FAIL: {num}{ext} - {e}')
print('DONE')