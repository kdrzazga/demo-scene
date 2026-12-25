new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    width: 1280,
    height: 720,
    backgroundColor: '#0d0906',
    scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
    callbacks: { preBoot: game => game.registry.set('canChooseBranch', true) },
    scene: [
        EntranceScene, ReserveScene, ChamberScene, BattleScene, DragonScene, EndingScene
    ]
});
