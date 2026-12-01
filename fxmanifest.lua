fx_version 'cerulean'
game 'gta5'
author 'Swecih'

description 'Wonev Shops - QBCore / ESX Legacy / Qbox'
version '2.0.0'

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css',
    'ui/app.js',
    'ui/assets/*.webp'
}

shared_scripts {
    'shared/config.lua',
    'shared/locales.lua'
}

client_script 'client/client.lua'

server_scripts {
    'server/bridge.lua',
    'server/server.lua'
}
