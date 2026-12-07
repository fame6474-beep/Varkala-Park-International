import os
import io
import time
import requests
from PIL import Image
from ddgs import DDGS

OUTPUT_DIR = r"d:\Hybrid Bar, Restraunt , Hotel rooms , Billing\frontend\assets\images"
os.makedirs(OUTPUT_DIR, exist_ok=True)

ITEMS = [
    {"id": "1", "name": "Lemount Black Rum", "query": "Le Mount Black Rum bottle OR Le Mount Deluxe Rum"},
    {"id": "2", "name": "Old Port Deluxe", "query": "Amrut Old Port Deluxe Matured Rum bottle"},
    {"id": "3", "name": "Jawan XXX Rum", "query": "Jawan XXX Rum Kerala Travancore bottle"},
    {"id": "4", "name": "Bacardi Guava", "query": "Bacardi Breezer Guava bottle OR Bacardi Limon bottle"},
    {"id": "5", "name": "McDowell's No.1 Rum", "query": "McDowell's No 1 Celebration Rum bottle"},
    {"id": "6", "name": "DSP Black Deluxe", "query": "Directors Special Black Deluxe Whisky bottle"},
    {"id": "7", "name": "Royal Stag Deluxe", "query": "Royal Stag Deluxe Whisky bottle"},
    {"id": "8", "name": "Green Label Whisky", "query": "Officers Choice Blue whisky bottle OR Green Label whisky bottle"},
    {"id": "9", "name": "Mansion House Brandy", "query": "Mansion House French Brandy bottle"},
    {"id": "10", "name": "McDowell's Brandy", "query": "McDowell's No 1 VSOP Brandy bottle"},
    {"id": "11", "name": "MGM Orange Vodka", "query": "Magic Moments Orange Vodka bottle OR MGM Vodka bottle"},
    {"id": "12", "name": "Grayson's Kingswell", "query": "Kingswell Deluxe whisky bottle OR Graysons brandy bottle"},
    {"id": "13", "name": "Mood Maker Orange", "query": "Honey Bee Brandy bottle Kerala OR Mood Maker Brandy"},
    {"id": "14", "name": "Blue Riband Gin", "query": "Blue Riband Extra Dry Gin Carew bottle"},
    {"id": "15", "name": "Budweiser Magnum Pint", "query": "Budweiser Magnum beer bottle pint"},
    {"id": "16", "name": "Kingfisher Ultra Max", "query": "Kingfisher Ultra Max beer bottle pint"},
    {"id": "17", "name": "Kingfisher Premium Pint", "query": "Kingfisher Premium Lager beer bottle pint"},
    {"id": "18", "name": "Foster's Strong Pint", "query": "Fosters Strong beer bottle pint"},
    {"id": "19", "name": "Sterren 7 Strong", "query": "Sterren 7 Strong beer bottle SNJ"},
    {"id": "20", "name": "Bullet Super Strong", "query": "Bullet Super Strong beer bottle India"},
    {"id": "21", "name": "Classic Margarita", "query": "Classic Margarita cocktail salt rim glass"},
    {"id": "22", "name": "Old Fashioned", "query": "Old Fashioned cocktail whiskey glass orange peel"},
    {"id": "23", "name": "Roasted Cashew", "query": "Roasted salted cashews bar snack bowl"},
    {"id": "24", "name": "Peanut Masala", "query": "Masala peanuts bar snack bowl"},
    {"id": "25", "name": "Chicken Tikka", "query": "Chicken Tikka platter sizzling garnish"},
    {"id": "26", "name": "Coca Cola", "query": "Coca Cola glass bottle chilled"},
    {"id": "27", "name": "Club Soda", "query": "Kinley Club Soda bottle OR Schweppes soda bottle"},
    {"id": "28", "name": "Mineral Water", "query": "Kinley packaged drinking water bottle"}
]

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
}

def download_and_save(item):
    item_id = item["id"]
    dest_path = os.path.join(OUTPUT_DIR, f"{item_id}.jpg")
    
    print(f"\nSearching for [{item_id}] {item['name']}...")
    try:
        with DDGS() as ddgs:
            results = list(ddgs.images(item["query"], max_results=6))
    except Exception as e:
        print(f"  Search error: {e}")
        return False

    if not results:
        print(f"  No results found for {item['query']}")
        return False

    for r in results:
        # Try direct image first, then thumbnail
        candidates = [r.get("image"), r.get("thumbnail")]
        for url in candidates:
            if not url:
                continue
            try:
                resp = requests.get(url, headers=headers, timeout=8)
                if resp.status_code == 200 and len(resp.content) > 3000:
                    img = Image.open(io.BytesIO(resp.content))
                    img = img.convert('RGB')
                    # Resize to max 600x600 maintaining aspect ratio
                    img.thumbnail((600, 600), Image.Resampling.LANCZOS)
                    img.save(dest_path, "JPEG", quality=88)
                    size_kb = os.path.getsize(dest_path) / 1024
                    print(f"  SUCCESS saved {item_id}.jpg ({size_kb:.1f} KB) from {url[:60]}...")
                    return True
            except Exception as e:
                # print(f"    Failed {url[:40]}: {e}")
                pass
    
    print(f"  FAILED to download an image for {item['name']}")
    return False

def main():
    success_count = 0
    for item in ITEMS:
        if download_and_save(item):
            success_count += 1
        time.sleep(0.5)
    print(f"\nDone! Downloaded {success_count}/{len(ITEMS)} images.")

if __name__ == "__main__":
    main()
