new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    width: 1280,
    height: 720,
    backgroundColor: '#0a0f0d',
    scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
    scene: [InterrogationScene, ZuzaScene, ChaseFightScene, GasScene, AftermathScene, DealScene, BriefingScene, SewerScene, SewerFightScene, DuelScene, HideoutFightScene, AccusationScene, SquadFightScene, EndingScene, AttackScene],
    callbacks: {
        preBoot: game => game.registry.set('caseFile', new CaseFile())
    }
});
