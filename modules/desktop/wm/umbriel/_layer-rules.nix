_: [
  {
    match.namespace = "^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd|desktop-widget-[^\"]*)$";
    blur = true;
    blur_ignore_alpha = 0.5;
    blur_popups = true;
  }

  {
    match.namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
    blur_optimized = false;
  }
]
