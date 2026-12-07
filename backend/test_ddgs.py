from ddgs import DDGS
import json

with DDGS() as ddgs:
    results = list(ddgs.images('Old Port Deluxe rum bottle', max_results=3))
    print(json.dumps(results, indent=2))
