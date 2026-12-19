Steam artwork used by 6_add_to_steam.sh

  offline/   "Football Life 27"           FL27 artwork
  online/    "Football Life 27 (Online)"  same artwork + green PESBUL ONLINE badge

  portrait.png   600 x 900    library capsule
  wide.png       920 x 430    wide capsule / recent games
  hero.png      1920 x 620    banner on the game page
  logo.png                    logo over the banner (transparent)
  icon.png       512 x 512    icon

Own images: replace the files (same names) and run ./6_add_to_steam.sh again.
make_online_art.py rebuilds online/ from offline/:
  python3 make_online_art.py offline online
