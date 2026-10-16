{
  output = {
    blocklist = [];
    "bass_enhancer#0" = {
      amount = 0;
      blend = 3;
      bypass = false;
      floor = 20;
      floor-active = true;
      harmonics = 8.5;
      input-gain = 0;
      output-gain = 0;
      scope = 100;
    };
    "equalizer#0" = let
      bands = {
        band0 = {
          frequency = 26;
          gain = 6;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band1 = {
          frequency = 41;
          gain = 4;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band10 = {
          frequency = 1631;
          gain = 2;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band11 = {
          frequency = 4096;
          gain = 4;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band12 = {
          frequency = 6493;
          gain = 6;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band13 = {
          frequency = 10291;
          gain = 4;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band14 = {
          frequency = 16310;
          gain = 2;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band2 = {
          frequency = 65;
          gain = 3;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band3 = {
          frequency = 103;
          gain = 1;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band4 = {
          frequency = 163;
          gain = 0;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band5 = {
          frequency = 258;
          gain = -1;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band6 = {
          frequency = 410;
          gain = 1;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band7 = {
          frequency = 649;
          gain = -1;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band8 = {
          frequency = 1029;
          gain = 0;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
        band9 = {
          frequency = 1631;
          gain = 0;
          mode = "RLC (BT)";
          mute = false;
          q = 2.2;
          slope = "x1";
          solo = false;
          type = "Hi-shelf";
          width = 4;
        };
      };
    in {
      balance = 0;
      bypass = false;
      input-gain = 0;
      left = bands;
      right = bands;
      mode = "IIR";
      num-bands = 15;
      output-gain = 0;
      pitch-left = 0;
      pitch-right = 0;
      split-channels = false;
    };
    plugins_order = [
      "equalizer#0"
      "bass_enhancer#0"
    ];
  };
}
