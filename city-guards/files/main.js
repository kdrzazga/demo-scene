new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    width: 1280,
    height: 720,
    backgroundColor: '#0a0f0d',
    scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
    scene: [TitleScene, AttackScene, InterrogationScene, ZuzaScene, ChaseFightScene, GasScene, AftermathScene, DealScene, BriefingScene, SewerScene, SewerFightScene, DuelScene, HideoutFightScene, AccusationScene, SquadFightScene, EndingScene]
});
