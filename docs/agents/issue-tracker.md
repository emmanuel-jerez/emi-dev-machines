# Issue tracker

The shared `code-review` skill reads this file to fetch the spec behind a
change. This repository tracks work as GitHub pull requests and issues in its
GitHub repository, the `origin` remote.

- A pull-request reference such as `#67` is read with
  `gh-agent pr view 67 --comments`, as the `github-pr` skill describes.
- An issue reference such as `#123` is read with `gh-agent issue view 123`.
  GitHub numbers pull requests and issues in one sequence, so if one command
  finds nothing, try the other.
- Only the implementation agent runs gh-agent. Review sub-agents never run it;
  the implementation agent passes them what it read.
