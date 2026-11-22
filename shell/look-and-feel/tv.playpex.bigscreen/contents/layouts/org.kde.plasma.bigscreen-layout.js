// Playpex: the Bigscreen layout with Playpex TV's wallpaper instead of the
// stock slideshow (based on org.kde.plasma.bigscreen's layout script).

var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    var desk = desktopsArray[j];
    desk.wallpaperPlugin = "org.kde.image";
    desk.currentConfigGroup = new Array("Wallpaper", "org.kde.image", "General");
    desk.writeConfig("Image", "file:///usr/share/wallpapers/Playpex/contents/images/3840x2160.jpg");

    if (j == 0) {
        desk.currentConfigGroup = new Array("Shortcuts");
        desk.writeConfig("global", "Meta+F1");
    }
}
