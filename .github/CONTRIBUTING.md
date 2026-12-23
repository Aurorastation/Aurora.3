# Contributing

This guide covers contribution policies and the pull request process.

## Required reading

Before making code changes, read and follow the
[Coding and Style Standards](guides/STYLE.md). That guide is the authoritative
source for implementation conventions, including DM style, lifecycle,
movement, globals, user output, and database naming.

For setup and validation, see the [project README](../README.md),
[build instructions](../tools/build/README.md), and, for frontend changes,
[TGUI documentation](../tgui/README.md).

## Licensing

Aurora Station code is licensed under the [GNU Affero General Public License version 3](https://www.gnu.org/licenses/agpl-3.0.en.html), which can be found in full in LICENSE-AGPL3.txt.

Commits with a git authorship date prior to `1420675200 +0000` (2015/01/08 00:00) are licensed under the GNU General Public License version 3, which can be found in full in LICENSE-GPL3.txt.

All commits whose authorship dates are not prior to `1420675200 +0000` are assumed to be licensed under AGPL v3, if you wish to license under GPL v3 please make this clear in the commit message and any added files.

All assets including icons and sound are under a [Creative Commons 3.0 BY-SA](https://creativecommons.org/licenses/by-sa/3.0/) license unless otherwise indicated.

## GitHub Standards

### Sub-licensing External Content

**When does this section apply to me?** When you are integrating content that is **not** licensed under [AGPLv3](https://www.gnu.org/licenses/agpl-3.0.en.html) (code)
or [Creative Commons 3.0 BY-SA](https://creativecommons.org/licenses/by-sa/3.0/) (icons and sounds). The most common application here is for icons and sounds gathered
from an external source or repository.

As a contributor, you must do your utmost to pay respect to international copyright law. This means that, if copying code or content from an external source, you **must**
be aware of what license it is published under. And you must ensure that the conditions of said license are followed when integrating the content into the codebase. (Sometimes
this is not possible, and the content cannot be used.)

**If you cannot locate or reasonably dicern authorship or the license associated with given content, we ask that you not submit it into a pull request.**

As a courtesy, attribution of authorship is also encouraged, even if the license of the content does not require this outright. Generally this is done in the PR by declaring
the source of the material, the author(s) (if known), and adding similar attributions to the relevant changelog entry (if applicable). This may be both done in the `author` field
or within the plain text describing the change itself.

When reading the sub-sections that follow, note that these will be **generalizations**, and the specifics will be dictated by the license itself.

#### Code

Code from most other open source SS13 code bases is GPLv3 or AGPLv3. This means that it's free to be copied without any additional effort. Though any notes of authorship within
the code files, if presents, must be kept intact. Be wary of **Goon**: their code is licensed under CC-BY-SA-NC and is **not** directly compatible with our codebase's license.
Porting Goon code directly is highly discouraged as a result.

If the code is external, or licensed under something else (example being the TGS library), then ensure that the copyright notices within the file(s) (if present) are kept intact,
and that a separate license file (if present in/packaged with the original source) is added to the repository. This generally means that you have to put all of the code you are
porting in this manner into a `modules/` sub folder, and stick the license file in there.

#### Other Assets (Sound, Icons)

If the material is distributed under CC-BY-SA 3.0, then it can go straight into the relevant folders, as long as you attribute the author(s) in the PR and changelog if they can be
identified.

In any other case, create a subfolder somewhere in the relevant structure, stick the items in there, and provide a copy of the license with the content. Also, ensure that the
license permits the intended use of the content in the appropriate manner.

### Peer Review

All pull requests are subject to peer review prior to being merged. After said reviews, they are given a final once-over by a maintainer and
then merged if good.

A **feature** pull request will require **two** reviews, with one of them being a community developer's.
The other review can come from a "trusted reviewer" or a developer.
Contributors who have shown that they are capable of properly reviewing pull requests can request the "trusted reviewer" role.
There is also a minimum time-out of **three days** before a feature pull request can be merged.
This is to ensure that there is enough time to review and discuss new additionsfrom the game.

A **bug fix** pull request will require **two** reviews, if it is to be merged in the first 24 hours, or **one** following the first 24 hours.

### Prefer Atomic Pull-Requests

Pull requests should do **one** thing.

This means that a series of small, dependant pull requests is preferred over one large, monolithic one.
Developers and maintainers may request that you break up a pull request into multiple smaller pull requests
to enforce this standard at their discretion.

Small pull requests allow for easier reverting, easier (and faster!) reviewing and deliberation, and enable
developers in the future to more easily locate all changes relevant to a potential issue.

### Changelogs

Changelogs are automatically parsed from within the `html/changelogs` folder. A readme file exists there with specific information on how to
create and manage changelogs. All pull requests which contain player-visible changes are required to have a changelog. Any others, like pull
requests containing background system tweaks, minor optimizations, admin systems, etcetera, do not necessarily require a changelog.

Changelogs should be written in a concise and clear manner. There is no need for long winded explanations or too much detail (such as
specific numbers, values, etcetera) in a changelog. If necessary, the PR can be tagged as **wiki update** for a wiki article to be written
about it.

## HTML UI Standards

### UI conversion policy

Due to our current situation with 5 different HTML UI systems we are now enforcing a policy that all new UIs should be made using the TGUI system. This policy also applies to editing existing UIs, with the following exceptions:

1.  Modification is security / severe bug fix.
2.  It is typo fix.
3.  Touched UI file is too large.
4.  TGUI can't accommodate that type of UI.

