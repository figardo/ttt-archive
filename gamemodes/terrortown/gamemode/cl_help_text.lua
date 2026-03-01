-- This is fucking terrible, but garry doesn't let you use resource.AddFile on
-- stuff inside the /gamemode/ directory. This means I have to clutter up the
-- /resources/ directory or something. That sucks, so for now this will have to
-- do.

HELPTEXT = [[<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN"
  "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd">

<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="en" lang="en">
  <head>
    <meta http-equiv="Content-type" content="text/html; charset=utf-8" />
    <title>Help</title>
    <style type="text/css">
      body { 
        background-color: rgb(10, 10, 10); 
        font-family: Verdana, sans-serif; 
        font-size: 10pt;
        color: #DDD;
        padding-right: 25px;
      }

      h1 { font-size: 14pt; text-align: center; }
      h3 { font-size: 11pt; }

      a {
        display: block;
        width: 97%;
        font: bold 12pt trebuchet ms,verdana;
        color: white;
        background-color: rgb(0, 150, 0);
        padding: 3px;
        cursor: pointer;
        border: 1px solid rgb(0,150,0);
        border-left: 0px;
        margin-top: 5px;
      }

      a:hover {
        background-color: rgb(0,170,0);
      }

      a:hover .hint {
        color: black;
      }

      table.keys {
        border-collapse: collapse;
        width: 95%;
      }

      td { 
        border: 1px solid #ccc;
        text-align: center;
        padding: 3px;
      }

      div {
        padding-left: 5px;
        width: 97%;
        border: 1px solid rgb(0,150,0);
      }

      div p {
        padding: 3px;
        margin: 10px;
      }

      span.hint {
        display: none;
        position: absolute;
        right: 100px;
        font-size: 11pt;
        color: rgb(0, 120, 0);
      }
    </style>
    <script type="text/javascript">
      function toggleHide(id) {
        var obj = document.getElementById(id)
        if (obj.style.display == "none") {
          obj.style.display = "block";
        } else {
          obj.style.display = "none";
        }
        return false;
      }
    </script>
  </head>
  <body>
    <h1>Trouble in Terrorist Town Help</h1>

    <a onclick="return toggleHide('basics')">1. Basics <span class="hint">Click to show/hide</span></a>
    <div id="basics"> <!-- style="display:none;" -->
    <p>Trouble in Terrorist Town (TTT) revolves around a group of Terrorists (the players) who have traitors among them (referred to simply as "the traitors"). The traitors' goal is to eliminate all Terrorists who are not traitors. The loyal, innocent terrorists (the so-called "innocents") must of course prevent themselves from being murdered. However, the innocents do not know who is a traitor, and who is innocent...</p>

    <p>The traitors are randomly selected at the start of the round from the group of active players. The number of traitors is a server-defined percentage of the total playercount (there is always at least one traitor). When the round starts, the traitors are notified and the game begins.</p>

    <p>In order to beat the superior number of innocent players, traitors must use the fact that their identity is not known (yet). How they do so is up to them.</p>
    </div>

    <a onclick="return toggleHide('winning')">2. Winning <span class="hint">Click to show/hide</span></a>
    <div id="winning"> <!-- style="display:none;" -->
    <p>The traitors win when all innocents are dead. The innocents win when all traitors are dead, or the time limit is reached with at least one innocent terrorist alive.</p>

    <p>Individual players gain points by killing innocents when traitors, or traitors when innocent. Simply surviving the round is also worth points.</p>

    <p>Teamkilling costs you a lot of points, and may also lead to other measures. When playing as innocent, try to avoid immediately shooting everyone who looks remotely suspicious. You may well be gunning down someone from your own side, who might even save your ass later.</p>
    </div>

    <a onclick="return toggleHide('rounds')">3. Rounds <span class="hint">Click to show/hide</span></a>
    <div id="rounds"> <!-- style="display:none;" -->
    <p>Each round has three phases: <em>preparing</em>, <em>active</em>, and <em>complete</em>.</p>

    <p>In the preparation phase, all players spawn and can start gathering weapons, exploring the map and getting into position.</p>

    <p>When the round starts (and enters the <em>active</em> phase), the traitors are selected and notified. The round timer starts ticking down and the traitors have to start their dirty business.</p>

    <p>As soon as either party has won, a victory screen is shown and the <em>round complete</em> phase starts. In this short phase everyone gets a chance to look through the victory screen, and any surviving players can kill each other in a free for all (these kills will not count for or against your score). When the time is up, a new round starts with a new preparation phase.</p>
    </div>

    <a onclick="return toggleHide('death')">4. Death <span class="hint">Click to show/hide</span></a>
    <div id="death"> <!-- style="display:none;" -->
    <p>Many servers run the gamemode in <em>detective mode</em>. This means when someone dies, you will not see it immediately on the scoreboard or in a death notice. Instead someone must find the body and search it (using the Use key, default "E") to identify it.</p>
    
    <p>Once a dead player's body has been identified, he will no longer show as living Terrorist on the scoreboard, but will be shown as "Confirmed Dead".</p>
    
    <p>Dead players and other spectators can also see players who are "Missing In Action", meaning they are dead but their body has not been identified yet. Note that living players do not have this information.</p>
    
    <p>Servers that do <em>not</em> run in detective mode will show dead players as being on the Spectator team as soon as they die.</p>
    </div>

    <a onclick="return toggleHide('chat')">5. Chat <span class="hint">Click to show/hide</span></a>
    <div id="chat"> <!-- style="display:none;" -->
    <p>As a spectator, you cannot communicate with the living players if a round is active. This prevents spectators from revealing the traitors, and other game-spoiling information.</p>
    
    <p>If you are a spectator, only other spectators will hear your voice chat. You can text chat with fellow spectators by using the team chat key.</p>
    
    <p>As a living player, everyone will hear your voice chat. If you are a traitor, you can use the Sprint key (default "Shift") to send your voicechat only to other traitors.</p>
    </div>
    
	<a onclick="return toggleHide('equipment')">6. Traitor Equipment <span class="hint">Click to show/hide</span></a>
    <div id="equipment"> <!-- style="display:none;" -->
	<p>Traitors have the ability to grant themselves a single piece of special equipment from a selection of useful items and weapons. They can only do this once per round. If a traitor carrying a special weapon dies, it will drop just like his other weapons, and can be picked up by anyone. However, you can only carry a single piece of special equipment at any time. Hence, if you already have C4 in your inventory, you cannot also pickup a silenced pistol that someone dropped. Items also count towards this limit, so wearing body armor will prevent you from using special weapons.</p>

	<p>If you are a traitor, press the "Context Menu" key (default is "C") to open the equipment screen. Select your choice and confirm it to receive the equipment. In this menu you can also destroy any equipment you are currently carrying, so that you can for example get rid of your body armor so that you can carry a special weapon you found.</p>
    </div>

    <a onclick="return toggleHide('key')">7. Keys <span class="hint">Click to show/hide</span></a>
    <div id="key"> <!-- style="display:none;" -->
    <p>The following keys perform a special function in TTT:</p>

    <table class="keys">
      <tr><th>Keyboard menu name</th><th>Default key</th><th>Function in TTT</th></tr>
      <tr><td>Spawn Menu</td><td>Q</td><td>Drop weapon (including ammo)</td></tr>
      <tr><td>Context Menu</td><td>C</td><td>Equipment menu (works only when traitor)</td></tr>
      <tr><td>Sprint</td><td>Shift</td><td>Voicechat sent only to traitors (works only when traitor)</td></tr>
      <tr><td>Suit Zoom</td><td>(none)</td><td>Shows quickchat/radio commands (see below)</td></tr>
      <tr><td>Walk</td><td>Alt</td><td>Mute voice of living players (works only when spectator)</td></tr>
      <tr><td>Numpad Enter</td><td>Numpad Enter</td><td>Toggle Disguiser (works only if you have a Disguiser)</td></tr>
      <tr><td>Show Help</td><td>F1</td><td>Shows special TTT help and settings menu</td></tr>
    </table>
    
    <h3>Quickchat/radiocommand keys</h3>
    <p>Pressing the key that Suit Zoom is set to in your keyboard configuration will show a little popup with voice commands. Pressing the number key listed for a voice command will send the text to the chat. For some commands this will include the name of the player you are aiming at.</p>
    
    <p>You may want to bind certain voice commands to dedicated keys, especially if you don't have a microphone and find you can't type quickly enough in sticky situations. I assume you know how to bind a key that isn't in the keyboard menu. If not either google on something like "bind key Source" or ask people.</p>
    
    <p>The console command used to send a quickchat is "ttt_radio". You need to supply which quickchat text to send by adding its name, for example: "ttt_radio help" to send the "Help!" chat. Binding that to a key could look like:</p>
    
    <p><tt>bind "h" "ttt_radio help"</tt></p>
    
    <p>Entered into the console of course. These are the possible quickchat names:</p>
    
    <table class="keys">
        <tr><th>Name</th><th>Text</th></tr>
        <tr><td>yes</td><td>Yes.</td></tr>
        <tr><td>no</td><td>No.</td></tr>
        <tr><td>help</td><td>Help!</td></tr>
        <tr><td>imwith</td><td>I'm with (player you aim at).</td></tr>
        <tr><td>see</td><td>I see (player you aim at).</td></tr>
        <tr><td>traitor</td><td>(player you aim at) is the traitor!</td></tr>
        <tr><td>suspect</td><td>(player you aim at) acts suspicious.</td></td>
    </table>
    </div>

  </body>
</html>
]];
