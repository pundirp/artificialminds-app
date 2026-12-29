# The Still Point widget

The widget shows one picture from Still Point each day, in small, medium and large, and in extra-large on the iPad. The picture comes first, and the title and "Still Point" are a small label.

The pictures in `WidgetPosters/` are finished posters. They were made one by one, and the owner said yes to them. The phone adds the border, the shadow and the words, from `WidgetPosters/posters.json`. Never edit that folder by hand, and never let the app choose a cut by itself.

## When the gallery changes

A picture that is new, has a new file or has a new title needs four new posters before the next build. The check `bundle-complete` stops the build until they are there.

1. The posters are made in the owner's project folder, in `exploration/green-room/31-ios-app/still-point-posters`. Its README.md has the steps, from the first cut to the owner's yes. Do not make posters in this repository.
2. The steps there end with a new `for-the-app/widget-posters.zip`. Put its folder `WidgetPosters` at the top of this repository, in the place of the old one.
3. Run the check again.

If you cannot reach that folder, stop and ask the owner. Do not leave the picture out, and do not loosen the check.
