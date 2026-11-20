package com.dshmmd.soundify

import com.ryanheise.audioservice.AudioServiceFragmentActivity

// AudioServiceFragmentActivity keeps the Flutter engine shared with the background
// audio service, so playback survives leaving the app.
class MainActivity : AudioServiceFragmentActivity()
