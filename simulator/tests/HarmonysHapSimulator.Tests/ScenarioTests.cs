using HarmonysHapSimulator.Core;
using Xunit;

namespace HarmonysHapSimulator.Tests;

public class ScenarioTests
{
    [Fact]
    public async Task BuiltInScenarios_AllPass()
    {
        var runner = new ScenarioRunner();
        var results = await runner.RunAllAsync();
        var failed = results.Where(r => !r.Passed).Select(r => $"{r.Name}: {r.Detail}").ToList();
        Assert.True(failed.Count == 0, string.Join("; ", failed));
        Assert.Equal(8, results.Count);
    }
}
