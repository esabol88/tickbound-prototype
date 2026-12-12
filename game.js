
var Module;

if (typeof Module === 'undefined') Module = eval('(function() { try { return Module || {} } catch(e) { return {} } })()');

if (!Module.expectedDataFileDownloads) {
  Module.expectedDataFileDownloads = 0;
  Module.finishedDataFileDownloads = 0;
}
Module.expectedDataFileDownloads++;
(function() {
 var loadPackage = function(metadata) {

  var PACKAGE_PATH;
  if (typeof window === 'object') {
    PACKAGE_PATH = window['encodeURIComponent'](window.location.pathname.toString().substring(0, window.location.pathname.toString().lastIndexOf('/')) + '/');
  } else if (typeof location !== 'undefined') {
      // worker
      PACKAGE_PATH = encodeURIComponent(location.pathname.toString().substring(0, location.pathname.toString().lastIndexOf('/')) + '/');
    } else {
      throw 'using preloaded data can only be done on a web page or in a web worker';
    }
    var PACKAGE_NAME = 'game.data';
    var REMOTE_PACKAGE_BASE = 'game.data';
    if (typeof Module['locateFilePackage'] === 'function' && !Module['locateFile']) {
      Module['locateFile'] = Module['locateFilePackage'];
      Module.printErr('warning: you defined Module.locateFilePackage, that has been renamed to Module.locateFile (using your locateFilePackage for now)');
    }
    var REMOTE_PACKAGE_NAME = typeof Module['locateFile'] === 'function' ?
    Module['locateFile'](REMOTE_PACKAGE_BASE) :
    ((Module['filePackagePrefixURL'] || '') + REMOTE_PACKAGE_BASE);

    var REMOTE_PACKAGE_SIZE = metadata.remote_package_size;
    var PACKAGE_UUID = metadata.package_uuid;

    function fetchRemotePackage(packageName, packageSize, callback, errback) {
      if (window.SCYLD_DATA) { var b = atob(window.SCYLD_DATA), u = new Uint8Array(b.length); for (var i = 0; i < b.length; i++) u[i] = b.charCodeAt(i); window.SCYLD_DATA = null; callback(u.buffer); return; }
      var xhr = new XMLHttpRequest();
      xhr.open('GET', packageName, true);
      xhr.responseType = 'arraybuffer';
      xhr.onprogress = function(event) {
        var url = packageName;
        var size = packageSize;
        if (event.total) size = event.total;
        if (event.loaded) {
          if (!xhr.addedTotal) {
            xhr.addedTotal = true;
            if (!Module.dataFileDownloads) Module.dataFileDownloads = {};
            Module.dataFileDownloads[url] = {
              loaded: event.loaded,
              total: size
            };
          } else {
            Module.dataFileDownloads[url].loaded = event.loaded;
          }
          var total = 0;
          var loaded = 0;
          var num = 0;
          for (var download in Module.dataFileDownloads) {
            var data = Module.dataFileDownloads[download];
            total += data.total;
            loaded += data.loaded;
            num++;
          }
          total = Math.ceil(total * Module.expectedDataFileDownloads/num);
          if (Module['setStatus']) Module['setStatus']('Downloading data... (' + loaded + '/' + total + ')');
        } else if (!Module.dataFileDownloads) {
          if (Module['setStatus']) Module['setStatus']('Downloading data...');
        }
      };
      xhr.onerror = function(event) {
        throw new Error("NetworkError for: " + packageName);
      }
      xhr.onload = function(event) {
        if (xhr.status == 200 || xhr.status == 304 || xhr.status == 206 || (xhr.status == 0 && xhr.response)) { // file URLs can return 0
          var packageData = xhr.response;
          callback(packageData);
        } else {
          throw new Error(xhr.statusText + " : " + xhr.responseURL);
        }
      };
      xhr.send(null);
    };

    function handleError(error) {
      console.error('package error:', error);
    };

    function runWithFS() {

      function assert(check, msg) {
        if (!check) throw msg + new Error().stack;
      }
      Module['FS_createPath']('/', 'art', true, true);
      Module['FS_createPath']('/art', 'beasts16', true, true);
      Module['FS_createPath']('/art', 'board16', true, true);
      Module['FS_createPath']('/art', 'folk16', true, true);
      Module['FS_createPath']('/art', 'fonts', true, true);
      Module['FS_createPath']('/art', 'hero', true, true);
      Module['FS_createPath']('/art', 'people16', true, true);
      Module['FS_createPath']('/art', 'tiles16', true, true);
      Module['FS_createPath']('/art', 'title', true, true);
      Module['FS_createPath']('/art', 'ui16', true, true);
      Module['FS_createPath']('/', 'audio', true, true);
      Module['FS_createPath']('/audio', 'sfx', true, true);
      Module['FS_createPath']('/', 'data', true, true);
      Module['FS_createPath']('/', 'maps', true, true);
      Module['FS_createPath']('/', 'modes', true, true);
      Module['FS_createPath']('/', 'src', true, true);
      Module['FS_createPath']('/src', 'render', true, true);
      Module['FS_createPath']('/', 'tests', true, true);

      function DataRequest(start, end, crunched, audio) {
        this.start = start;
        this.end = end;
        this.crunched = crunched;
        this.audio = audio;
      }
      DataRequest.prototype = {
        requests: {},
        open: function(mode, name) {
          this.name = name;
          this.requests[name] = this;
          Module['addRunDependency']('fp ' + this.name);
        },
        send: function() {},
        onload: function() {
          var byteArray = this.byteArray.subarray(this.start, this.end);

          this.finish(byteArray);

        },
        finish: function(byteArray) {
          var that = this;

        Module['FS_createDataFile'](this.name, null, byteArray, true, true, true); // canOwn this data in the filesystem, it is a slide into the heap that will never change
        Module['removeRunDependency']('fp ' + that.name);

        this.requests[this.name] = null;
      }
    };

    var files = metadata.files;
    for (i = 0; i < files.length; ++i) {
      new DataRequest(files[i].start, files[i].end, files[i].crunched, files[i].audio).open('GET', files[i].filename);
    }


    var indexedDB = window.indexedDB || window.mozIndexedDB || window.webkitIndexedDB || window.msIndexedDB;
    var IDB_RO = "readonly";
    var IDB_RW = "readwrite";
    var DB_NAME = "EM_PRELOAD_CACHE";
    var DB_VERSION = 1;
    var METADATA_STORE_NAME = 'METADATA';
    var PACKAGE_STORE_NAME = 'PACKAGES';
    function openDatabase(callback, errback) {
      try {
        var openRequest = indexedDB.open(DB_NAME, DB_VERSION);
      } catch (e) {
        return errback(e);
      }
      openRequest.onupgradeneeded = function(event) {
        var db = event.target.result;

        if(db.objectStoreNames.contains(PACKAGE_STORE_NAME)) {
          db.deleteObjectStore(PACKAGE_STORE_NAME);
        }
        var packages = db.createObjectStore(PACKAGE_STORE_NAME);

        if(db.objectStoreNames.contains(METADATA_STORE_NAME)) {
          db.deleteObjectStore(METADATA_STORE_NAME);
        }
        var metadata = db.createObjectStore(METADATA_STORE_NAME);
      };
      openRequest.onsuccess = function(event) {
        var db = event.target.result;
        callback(db);
      };
      openRequest.onerror = function(error) {
        errback(error);
      };
    };

    /* Check if there's a cached package, and if so whether it's the latest available */
    function checkCachedPackage(db, packageName, callback, errback) {
      var transaction = db.transaction([METADATA_STORE_NAME], IDB_RO);
      var metadata = transaction.objectStore(METADATA_STORE_NAME);

      var getRequest = metadata.get("metadata/" + packageName);
      getRequest.onsuccess = function(event) {
        var result = event.target.result;
        if (!result) {
          return callback(false);
        } else {
          return callback(PACKAGE_UUID === result.uuid);
        }
      };
      getRequest.onerror = function(error) {
        errback(error);
      };
    };

    function fetchCachedPackage(db, packageName, callback, errback) {
      var transaction = db.transaction([PACKAGE_STORE_NAME], IDB_RO);
      var packages = transaction.objectStore(PACKAGE_STORE_NAME);

      var getRequest = packages.get("package/" + packageName);
      getRequest.onsuccess = function(event) {
        var result = event.target.result;
        callback(result);
      };
      getRequest.onerror = function(error) {
        errback(error);
      };
    };

    function cacheRemotePackage(db, packageName, packageData, packageMeta, callback, errback) {
      var transaction_packages = db.transaction([PACKAGE_STORE_NAME], IDB_RW);
      var packages = transaction_packages.objectStore(PACKAGE_STORE_NAME);

      var putPackageRequest = packages.put(packageData, "package/" + packageName);
      putPackageRequest.onsuccess = function(event) {
        var transaction_metadata = db.transaction([METADATA_STORE_NAME], IDB_RW);
        var metadata = transaction_metadata.objectStore(METADATA_STORE_NAME);
        var putMetadataRequest = metadata.put(packageMeta, "metadata/" + packageName);
        putMetadataRequest.onsuccess = function(event) {
          callback(packageData);
        };
        putMetadataRequest.onerror = function(error) {
          errback(error);
        };
      };
      putPackageRequest.onerror = function(error) {
        errback(error);
      };
    };

    function processPackageData(arrayBuffer) {
      Module.finishedDataFileDownloads++;
      assert(arrayBuffer, 'Loading data file failed.');
      assert(arrayBuffer instanceof ArrayBuffer, 'bad input to processPackageData');
      var byteArray = new Uint8Array(arrayBuffer);
      var curr;

        // copy the entire loaded file into a spot in the heap. Files will refer to slices in that. They cannot be freed though
        // (we may be allocating before malloc is ready, during startup).
        if (Module['SPLIT_MEMORY']) Module.printErr('warning: you should run the file packager with --no-heap-copy when SPLIT_MEMORY is used, otherwise copying into the heap may fail due to the splitting');
        var ptr = Module['getMemory'](byteArray.length);
        Module['HEAPU8'].set(byteArray, ptr);
        DataRequest.prototype.byteArray = Module['HEAPU8'].subarray(ptr, ptr+byteArray.length);

        var files = metadata.files;
        for (i = 0; i < files.length; ++i) {
          DataRequest.prototype.requests[files[i].filename].onload();
        }
        Module['removeRunDependency']('datafile_game.data');

      };
      Module['addRunDependency']('datafile_game.data');

      if (!Module.preloadResults) Module.preloadResults = {};

      function preloadFallback(error) {
        console.error(error);
        console.error('falling back to default preload behavior');
        fetchRemotePackage(REMOTE_PACKAGE_NAME, REMOTE_PACKAGE_SIZE, processPackageData, handleError);
      };

      openDatabase(
        function(db) {
          checkCachedPackage(db, PACKAGE_PATH + PACKAGE_NAME,
            function(useCached) {
              Module.preloadResults[PACKAGE_NAME] = {fromCache: useCached};
              if (useCached) {
                console.info('loading ' + PACKAGE_NAME + ' from cache');
                fetchCachedPackage(db, PACKAGE_PATH + PACKAGE_NAME, processPackageData, preloadFallback);
              } else {
                console.info('loading ' + PACKAGE_NAME + ' from remote');
                fetchRemotePackage(REMOTE_PACKAGE_NAME, REMOTE_PACKAGE_SIZE,
                  function(packageData) {
                    cacheRemotePackage(db, PACKAGE_PATH + PACKAGE_NAME, packageData, {uuid:PACKAGE_UUID}, processPackageData,
                      function(error) {
                        console.error(error);
                        processPackageData(packageData);
                      });
                  }
                  , preloadFallback);
              }
            }
            , preloadFallback);
        }
        , preloadFallback);

      if (Module['setStatus']) Module['setStatus']('Downloading...');

    }
    if (Module['calledRun']) {
      runWithFS();
    } else {
      if (!Module['preRun']) Module['preRun'] = [];
      Module["preRun"].push(runWithFS); // FS is not initialized yet, wait for it
    }

  }
  loadPackage({"package_uuid":"5dc2811d-dc24-4eb3-8b09-2eb9dd00595b","remote_package_size":1961579,"files":[{"filename":"/art/beasts16/bog_hound.png","crunched":0,"start":0,"end":974,"audio":false},{"filename":"/art/beasts16/marsh_rat.png","crunched":0,"start":974,"end":1688,"audio":false},{"filename":"/art/beasts16/marsh_spitter.png","crunched":0,"start":1688,"end":2681,"audio":false},{"filename":"/art/beasts16/stone_sentry.png","crunched":0,"start":2681,"end":3683,"audio":false},{"filename":"/art/beasts16/war_hound.png","crunched":0,"start":3683,"end":4686,"audio":false},{"filename":"/art/board16/pass.png","crunched":0,"start":4686,"end":6135,"audio":false},{"filename":"/art/board16/portraits.png","crunched":0,"start":6135,"end":8717,"audio":false},{"filename":"/art/board16/troops.png","crunched":0,"start":8717,"end":10711,"audio":false},{"filename":"/art/folk16/bellwarden.png","crunched":0,"start":10711,"end":12291,"audio":false},{"filename":"/art/folk16/steppe_khan.png","crunched":0,"start":12291,"end":13907,"audio":false},{"filename":"/art/folk16/uniter.png","crunched":0,"start":13907,"end":15503,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Bold.ttf","crunched":0,"start":15503,"end":70759,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-OFL.txt","crunched":0,"start":70759,"end":75111,"audio":false},{"filename":"/art/fonts/AtkinsonHyperlegible-Regular.ttf","crunched":0,"start":75111,"end":129459,"audio":false},{"filename":"/art/fonts/Cinzel-Bold.ttf","crunched":0,"start":129459,"end":198227,"audio":false},{"filename":"/art/fonts/Cinzel-OFL.txt","crunched":0,"start":198227,"end":202610,"audio":false},{"filename":"/art/hero/captain.png","crunched":0,"start":202610,"end":203288,"audio":false},{"filename":"/art/hero/captain16.png","crunched":0,"start":203288,"end":205352,"audio":false},{"filename":"/art/people16/aldo.png","crunched":0,"start":205352,"end":207308,"audio":false},{"filename":"/art/people16/bearer.png","crunched":0,"start":207308,"end":209252,"audio":false},{"filename":"/art/people16/bram.png","crunched":0,"start":209252,"end":211238,"audio":false},{"filename":"/art/people16/corran.png","crunched":0,"start":211238,"end":213252,"audio":false},{"filename":"/art/people16/cultist.png","crunched":0,"start":213252,"end":214915,"audio":false},{"filename":"/art/people16/dell.png","crunched":0,"start":214915,"end":216814,"audio":false},{"filename":"/art/people16/hanna.png","crunched":0,"start":216814,"end":218670,"audio":false},{"filename":"/art/people16/hesk.png","crunched":0,"start":218670,"end":220643,"audio":false},{"filename":"/art/people16/hild.png","crunched":0,"start":220643,"end":222652,"audio":false},{"filename":"/art/people16/host_axeman.png","crunched":0,"start":222652,"end":224577,"audio":false},{"filename":"/art/people16/host_bowman.png","crunched":0,"start":224577,"end":226404,"audio":false},{"filename":"/art/people16/host_spearman.png","crunched":0,"start":226404,"end":228061,"audio":false},{"filename":"/art/people16/mirel.png","crunched":0,"start":228061,"end":230196,"audio":false},{"filename":"/art/people16/ruk.png","crunched":0,"start":230196,"end":231518,"audio":false},{"filename":"/art/people16/sella.png","crunched":0,"start":231518,"end":233428,"audio":false},{"filename":"/art/people16/tam.png","crunched":0,"start":233428,"end":235411,"audio":false},{"filename":"/art/people16/wenna.png","crunched":0,"start":235411,"end":237173,"audio":false},{"filename":"/art/sprite_sheet.png","crunched":0,"start":237173,"end":240277,"audio":false},{"filename":"/art/tiles16/keep.png","crunched":0,"start":240277,"end":241477,"audio":false},{"filename":"/art/tiles16/keepset.png","crunched":0,"start":241477,"end":254135,"audio":false},{"filename":"/art/tiles16/world.png","crunched":0,"start":254135,"end":270968,"audio":false},{"filename":"/art/title/backdrop.png","crunched":0,"start":270968,"end":539260,"audio":false},{"filename":"/art/title/icons.png","crunched":0,"start":539260,"end":539628,"audio":false},{"filename":"/art/title/wordmark.png","crunched":0,"start":539628,"end":540565,"audio":false},{"filename":"/art/ui16/frames.png","crunched":0,"start":540565,"end":541195,"audio":false},{"filename":"/art/ui16/icons.png","crunched":0,"start":541195,"end":542563,"audio":false},{"filename":"/audio/sfx/crowd.ogg","crunched":0,"start":542563,"end":685932,"audio":true},{"filename":"/audio/sfx/drum1.ogg","crunched":0,"start":685932,"end":694040,"audio":true},{"filename":"/audio/sfx/drum2.ogg","crunched":0,"start":694040,"end":702255,"audio":true},{"filename":"/audio/sfx/drum3.ogg","crunched":0,"start":702255,"end":710391,"audio":true},{"filename":"/audio/sfx/drum_hi1.ogg","crunched":0,"start":710391,"end":718698,"audio":true},{"filename":"/audio/sfx/drum_hi2.ogg","crunched":0,"start":718698,"end":726904,"audio":true},{"filename":"/audio/sfx/grunt1.ogg","crunched":0,"start":726904,"end":733938,"audio":true},{"filename":"/audio/sfx/grunt2.ogg","crunched":0,"start":733938,"end":742469,"audio":true},{"filename":"/audio/sfx/grunt3.ogg","crunched":0,"start":742469,"end":750052,"audio":true},{"filename":"/audio/sfx/grunt4.ogg","crunched":0,"start":750052,"end":756441,"audio":true},{"filename":"/audio/sfx/grunt5.ogg","crunched":0,"start":756441,"end":763343,"audio":true},{"filename":"/audio/sfx/grunt6.ogg","crunched":0,"start":763343,"end":773750,"audio":true},{"filename":"/audio/sfx/hey1.ogg","crunched":0,"start":773750,"end":781544,"audio":true},{"filename":"/audio/sfx/hey10.ogg","crunched":0,"start":781544,"end":790685,"audio":true},{"filename":"/audio/sfx/hey2.ogg","crunched":0,"start":790685,"end":798863,"audio":true},{"filename":"/audio/sfx/hey3.ogg","crunched":0,"start":798863,"end":807252,"audio":true},{"filename":"/audio/sfx/hey4.ogg","crunched":0,"start":807252,"end":815208,"audio":true},{"filename":"/audio/sfx/hey5.ogg","crunched":0,"start":815208,"end":822986,"audio":true},{"filename":"/audio/sfx/hey6.ogg","crunched":0,"start":822986,"end":830870,"audio":true},{"filename":"/audio/sfx/hey7.ogg","crunched":0,"start":830870,"end":838335,"audio":true},{"filename":"/audio/sfx/hey8.ogg","crunched":0,"start":838335,"end":845248,"audio":true},{"filename":"/audio/sfx/hey9.ogg","crunched":0,"start":845248,"end":853318,"audio":true},{"filename":"/audio/sfx/holler1.ogg","crunched":0,"start":853318,"end":863090,"audio":true},{"filename":"/audio/sfx/holler10.ogg","crunched":0,"start":863090,"end":872287,"audio":true},{"filename":"/audio/sfx/holler11.ogg","crunched":0,"start":872287,"end":894134,"audio":true},{"filename":"/audio/sfx/holler12.ogg","crunched":0,"start":894134,"end":903796,"audio":true},{"filename":"/audio/sfx/holler13.ogg","crunched":0,"start":903796,"end":913365,"audio":true},{"filename":"/audio/sfx/holler14.ogg","crunched":0,"start":913365,"end":931721,"audio":true},{"filename":"/audio/sfx/holler2.ogg","crunched":0,"start":931721,"end":941323,"audio":true},{"filename":"/audio/sfx/holler3.ogg","crunched":0,"start":941323,"end":953100,"audio":true},{"filename":"/audio/sfx/holler4.ogg","crunched":0,"start":953100,"end":964663,"audio":true},{"filename":"/audio/sfx/holler5.ogg","crunched":0,"start":964663,"end":980902,"audio":true},{"filename":"/audio/sfx/holler6.ogg","crunched":0,"start":980902,"end":991157,"audio":true},{"filename":"/audio/sfx/holler7.ogg","crunched":0,"start":991157,"end":1004095,"audio":true},{"filename":"/audio/sfx/holler8.ogg","crunched":0,"start":1004095,"end":1015588,"audio":true},{"filename":"/audio/sfx/holler9.ogg","crunched":0,"start":1015588,"end":1025013,"audio":true},{"filename":"/audio/sfx/shout1.ogg","crunched":0,"start":1025013,"end":1044379,"audio":true},{"filename":"/audio/sfx/shout2.ogg","crunched":0,"start":1044379,"end":1056769,"audio":true},{"filename":"/audio/sfx/shout3.ogg","crunched":0,"start":1056769,"end":1077807,"audio":true},{"filename":"/conf.lua","crunched":0,"start":1077807,"end":1078169,"audio":false},{"filename":"/data/abilities.lua","crunched":0,"start":1078169,"end":1079544,"audio":false},{"filename":"/data/actions.lua","crunched":0,"start":1079544,"end":1083215,"audio":false},{"filename":"/data/actors.lua","crunched":0,"start":1083215,"end":1091215,"audio":false},{"filename":"/data/champions.lua","crunched":0,"start":1091215,"end":1091458,"audio":false},{"filename":"/data/duels.lua","crunched":0,"start":1091458,"end":1093337,"audio":false},{"filename":"/data/encounters.lua","crunched":0,"start":1093337,"end":1094165,"audio":false},{"filename":"/data/finds.lua","crunched":0,"start":1094165,"end":1096988,"audio":false},{"filename":"/data/fittings.lua","crunched":0,"start":1096988,"end":1097555,"audio":false},{"filename":"/data/folk.lua","crunched":0,"start":1097555,"end":1098964,"audio":false},{"filename":"/data/gear.lua","crunched":0,"start":1098964,"end":1101739,"audio":false},{"filename":"/data/globals.lua","crunched":0,"start":1101739,"end":1110102,"audio":false},{"filename":"/data/items.lua","crunched":0,"start":1110102,"end":1113483,"audio":false},{"filename":"/data/keepset16.lua","crunched":0,"start":1113483,"end":1116569,"audio":false},{"filename":"/data/palette.lua","crunched":0,"start":1116569,"end":1118065,"audio":false},{"filename":"/data/recipes.lua","crunched":0,"start":1118065,"end":1120215,"audio":false},{"filename":"/data/recruits.lua","crunched":0,"start":1120215,"end":1123318,"audio":false},{"filename":"/data/resources.lua","crunched":0,"start":1123318,"end":1123927,"audio":false},{"filename":"/data/rooms.lua","crunched":0,"start":1123927,"end":1128698,"audio":false},{"filename":"/data/sounds.lua","crunched":0,"start":1128698,"end":1142852,"audio":false},{"filename":"/data/sprites.lua","crunched":0,"start":1142852,"end":1162362,"audio":false},{"filename":"/data/statuses.lua","crunched":0,"start":1162362,"end":1163765,"audio":false},{"filename":"/data/stories.lua","crunched":0,"start":1163765,"end":1183985,"audio":false},{"filename":"/data/tasks.lua","crunched":0,"start":1183985,"end":1185995,"audio":false},{"filename":"/data/terrain.lua","crunched":0,"start":1185995,"end":1200276,"audio":false},{"filename":"/data/tiles.lua","crunched":0,"start":1200276,"end":1212832,"audio":false},{"filename":"/data/tiles16.lua","crunched":0,"start":1212832,"end":1216195,"audio":false},{"filename":"/data/war_events.lua","crunched":0,"start":1216195,"end":1217123,"audio":false},{"filename":"/data/war_host.lua","crunched":0,"start":1217123,"end":1217873,"audio":false},{"filename":"/main.lua","crunched":0,"start":1217873,"end":1253111,"audio":false},{"filename":"/maps/arena.lua","crunched":0,"start":1253111,"end":1254057,"audio":false},{"filename":"/maps/crypt.lua","crunched":0,"start":1254057,"end":1256388,"audio":false},{"filename":"/maps/fortress.lua","crunched":0,"start":1256388,"end":1290610,"audio":false},{"filename":"/maps/siege.lua","crunched":0,"start":1290610,"end":1292000,"audio":false},{"filename":"/maps/war_slice.lua","crunched":0,"start":1292000,"end":1293127,"audio":false},{"filename":"/modes/arena.lua","crunched":0,"start":1293127,"end":1295334,"audio":false},{"filename":"/modes/dungeon.lua","crunched":0,"start":1295334,"end":1295626,"audio":false},{"filename":"/modes/expedition.lua","crunched":0,"start":1295626,"end":1308862,"audio":false},{"filename":"/modes/fortress.lua","crunched":0,"start":1308862,"end":1358673,"audio":false},{"filename":"/modes/siege.lua","crunched":0,"start":1358673,"end":1364865,"audio":false},{"filename":"/src/actions.lua","crunched":0,"start":1364865,"end":1383022,"audio":false},{"filename":"/src/actor.lua","crunched":0,"start":1383022,"end":1386314,"audio":false},{"filename":"/src/board.lua","crunched":0,"start":1386314,"end":1442615,"audio":false},{"filename":"/src/brains.lua","crunched":0,"start":1442615,"end":1450674,"audio":false},{"filename":"/src/combat.lua","crunched":0,"start":1450674,"end":1460298,"audio":false},{"filename":"/src/data.lua","crunched":0,"start":1460298,"end":1476351,"audio":false},{"filename":"/src/expedition.lua","crunched":0,"start":1476351,"end":1508121,"audio":false},{"filename":"/src/fov.lua","crunched":0,"start":1508121,"end":1509643,"audio":false},{"filename":"/src/game.lua","crunched":0,"start":1509643,"end":1525902,"audio":false},{"filename":"/src/path.lua","crunched":0,"start":1525902,"end":1528671,"audio":false},{"filename":"/src/perception.lua","crunched":0,"start":1528671,"end":1532452,"audio":false},{"filename":"/src/render/atmos.lua","crunched":0,"start":1532452,"end":1550109,"audio":false},{"filename":"/src/render/board.lua","crunched":0,"start":1550109,"end":1675690,"audio":false},{"filename":"/src/render/menus.lua","crunched":0,"start":1675690,"end":1697853,"audio":false},{"filename":"/src/render/panel.lua","crunched":0,"start":1697853,"end":1714365,"audio":false},{"filename":"/src/render/vista.lua","crunched":0,"start":1714365,"end":1731287,"audio":false},{"filename":"/src/render.lua","crunched":0,"start":1731287,"end":1778296,"audio":false},{"filename":"/src/rng.lua","crunched":0,"start":1778296,"end":1779377,"audio":false},{"filename":"/src/rules.lua","crunched":0,"start":1779377,"end":1790333,"audio":false},{"filename":"/src/run.lua","crunched":0,"start":1790333,"end":1826023,"audio":false},{"filename":"/src/sound.lua","crunched":0,"start":1826023,"end":1832887,"audio":false},{"filename":"/src/status.lua","crunched":0,"start":1832887,"end":1836138,"audio":false},{"filename":"/src/story.lua","crunched":0,"start":1836138,"end":1846286,"audio":false},{"filename":"/src/util.lua","crunched":0,"start":1846286,"end":1849290,"audio":false},{"filename":"/src/world.lua","crunched":0,"start":1849290,"end":1857168,"audio":false},{"filename":"/tests/bot.lua","crunched":0,"start":1857168,"end":1868247,"audio":false},{"filename":"/tests/check.lua","crunched":0,"start":1868247,"end":1868649,"audio":false},{"filename":"/tests/run.lua","crunched":0,"start":1868649,"end":1958083,"audio":false},{"filename":"/tests/smoke.lua","crunched":0,"start":1958083,"end":1961579,"audio":false}]});

})();
