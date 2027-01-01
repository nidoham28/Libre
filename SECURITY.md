# Security Policy

## Reporting a vulnerability

Do not publish vulnerability details in public issues, discussions, or merge requests.

Report suspected vulnerabilities privately to the project maintainer and include:

- A clear description of the issue and affected component.
- Steps to reproduce or a minimal proof of concept.
- The impact and realistic attack scenario.
- Suggested mitigations, if available.
- Your preferred acknowledgement and credit details.

Please include the Libre commit or release version tested.

## Response expectations

- The maintainer will acknowledge the report when possible.
- The issue will be assessed before public disclosure.
- A remediation and disclosure plan should account for severity and downstream impact.
- Contributors should avoid testing that disrupts systems or affects other users.

## Safe handling

Until a fix is released:

- Do not access data beyond what is necessary to demonstrate the issue.
- Do not modify or destroy project or user data.
- Do not weaken existing authentication or authorization controls.
- Do not expose credentials, tokens, personal data, or private keys.

## Supported versions

Version support status should be maintained with releases. Until a formal support table is published, report findings against the current `main` branch and newest release.
