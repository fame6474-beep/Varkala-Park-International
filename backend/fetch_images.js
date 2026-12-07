const google = require('googlethis');
const fs = require('fs');
const https = require('https');
const http = require('http');

const products = [
  {id: '1', name: 'Lemount Black Rum bottle'},
  {id: '2', name: 'Old Port Deluxe Rum bottle'},
  {id: '3', name: 'Jawan XXX Rum bottle'},
  {id: '4', name: 'Bacardi Guava bottle'},
  {id: '5', name: 'McDowell No.1 Rum bottle'},
  {id: '6', name: 'DSP Black Deluxe Whisky bottle'},
  {id: '7', name: 'Royal Stag Deluxe Whisky bottle'},
  {id: '8', name: 'Green Label Whisky bottle'},
  {id: '9', name: 'Mansion House Brandy bottle'},
  {id: '10', name: 'McDowell Brandy bottle'},
  {id: '11', name: 'MGM Orange Vodka bottle'},
  {id: '12', name: 'Grayson Kingswell bottle'},
  {id: '13', name: 'Mood Maker Orange Vodka bottle'},
  {id: '14', name: 'Blue Riband Gin bottle'},
  {id: '15', name: 'Budweiser Magnum beer bottle'},
  {id: '16', name: 'Kingfisher Ultra Max beer bottle'},
  {id: '17', name: 'Kingfisher Premium beer bottle'},
  {id: '18', name: 'Foster Strong beer bottle'},
  {id: '19', name: 'Sterren 7 Strong beer bottle'},
  {id: '20', name: 'Bullet Super Strong beer bottle'},
  {id: '21', name: 'Classic Margarita drink'},
  {id: '22', name: 'Old Fashioned cocktail'},
  {id: '23', name: 'Roasted Cashew bowl'},
  {id: '24', name: 'Peanut Masala plate'},
  {id: '25', name: 'Chicken Tikka plate'},
  {id: '26', name: 'Coca Cola bottle'},
  {id: '27', name: 'Club Soda bottle'},
  {id: '28', name: 'Mineral Water bottle'},
];

const downloadImage = (url, filepath) => {
  return new Promise((resolve, reject) => {
    const client = url.startsWith('https') ? https : http;
    client.get(url, (res) => {
      if (res.statusCode === 200) {
        res.pipe(fs.createWriteStream(filepath))
           .on('error', reject)
           .once('close', () => resolve(filepath));
      } else {
        res.resume();
        reject(new Error(`Request Failed With a Status Code: ${res.statusCode}`));
      }
    }).on('error', reject);
  });
};

async function downloadAll() {
  const assetsDir = '../frontend/assets/images';
  if (!fs.existsSync(assetsDir)) {
    fs.mkdirSync(assetsDir, { recursive: true });
  }

  for (const p of products) {
    try {
      console.log(`Searching for ${p.name}...`);
      const images = await google.image(p.name, { safe: false });
      if (images && images.length > 0) {
        let downloaded = false;
        for (let i = 0; i < Math.min(images.length, 3); i++) {
          try {
            const url = images[i].url;
            await downloadImage(url, `${assetsDir}/${p.id}.jpg`);
            console.log(`Downloaded image for ${p.name}`);
            downloaded = true;
            break;
          } catch (e) {
            // try next image
          }
        }
        if (!downloaded) console.log(`Failed to download any image for ${p.name}`);
      }
    } catch (e) {
      console.log(`Error searching for ${p.name}: ${e.message}`);
    }
  }
}

downloadAll();
