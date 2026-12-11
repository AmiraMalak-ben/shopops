# ShopOps -- Blameless Post-Mortem

**Project:** ShopOps -- DevOps CI/CD and Monitoring on AWS\
**Environment:** AWS Academy Learner Lab, `us-east-1`\
**Cluster:** `eks-shopops`\
**Date:** December 2026\
**Status:** Infrastructure cleanup completed; some platform limitations
remained.

## 1. Summary

The ShopOps project aimed to deploy a containerized retail application
on Amazon EKS and demonstrate infrastructure automation, CI/CD,
monitoring, alerting, and autoscaling. Terraform was used to provision
AWS resources, Jenkins to automate the application pipeline, and
Prometheus/Grafana to observe Kubernetes workloads.

The project successfully provisioned the main AWS infrastructure and a
Jenkins server. The Jenkins job `shopops-ui-pipeline` was created and a
successful build was observed. However, the deployment and validation
process was affected by restrictions in the AWS Academy Learner Lab and
by Kubernetes monitoring-storage issues. The infrastructure was
ultimately removed with Terraform, which reported **30 resources
destroyed**.

## 2. What happened?

During the EKS deployment, the worker nodes did not initially join the
cluster as expected. Investigation showed that the Bottlerocket
worker-node startup process was affected by an explicit AWS
Organizations service control policy (SCP) denial for the
`ec2:DescribeInstances` action when using the Learner Lab role. This was
an environment-level permission restriction rather than an
application-code failure.

The Jenkins server was provisioned and the `shopops-ui-pipeline` job was
available. A successful build was observed, demonstrating that the CI/CD
job could execute.

During the monitoring work, the Prometheus/Grafana stack was installed,
but a later Helm upgrade/reinstallation left new monitoring pods in a
`Pending` state. The Grafana persistent volume claim and pod scheduling
therefore required further investigation before all monitoring checks
could be considered complete.

## 3. Impact

-   EKS worker-node readiness was delayed by the Learner Lab permission
    restriction.
-   Some Kubernetes deployment and monitoring validation steps could not
    be completed consistently.
-   Monitoring storage and pod scheduling required additional
    troubleshooting.
-   The limited duration and credits of the Learner Lab increased the
    importance of prioritizing diagnosis and cleanup.

No individual is responsible for these outcomes. They resulted from the
interaction between the project configuration, managed-service
requirements, and restrictions of the educational AWS environment.

## 4. Root causes and contributing factors

  -----------------------------------------------------------------------
  Area                                Cause or contributing factor
  ----------------------------------- -----------------------------------
  EKS worker nodes                    The Learner Lab SCP explicitly
                                      denied `ec2:DescribeInstances`,
                                      which affected worker-node startup.

  Monitoring                          New monitoring pods remained
                                      `Pending` after a Helm
                                      upgrade/reinstallation; PVC binding
                                      and scheduling needed further
                                      diagnosis.

  Lab environment                     Temporary credentials, restricted
                                      IAM permissions, limited session
                                      time, and budget constraints
                                      reduced troubleshooting
                                      flexibility.

  Validation                          Some end-to-end checks depended on
                                      a healthy and stable EKS
                                      worker-node pool.
  -----------------------------------------------------------------------

## 5. Response and recovery

The team inspected the EKS access configuration and worker-node status,
reviewed the monitoring pods and persistent volume claims, and verified
the Jenkins pipeline. To avoid unnecessary AWS charges after the
practical work, the cleanup procedure was carried out. Terraform
completed the destruction of the 30 resources tracked in its state, and
the EKS cluster was checked afterward.

The Terraform state bucket was intentionally kept during cleanup so that
the state remained available for verification. Resources created outside
Terraform, including the state bucket and any separately created
incident archive, require their own final verification.

## 6. Lessons learned and preventive actions

1.  **Validate permissions before provisioning.** Check the Learner Lab
    role and required EC2/EKS actions before creating the cluster.
    Confirm whether the lab permits the selected EKS node AMI and
    bootstrap operations.
2.  **Test a small deployment first.** Verify that worker nodes become
    `Ready` before installing the application and monitoring stack.
3.  **Validate storage early.** Check StorageClasses, PVC status, pod
    scheduling events, and available node capacity before relying on
    persistent monitoring components.
4.  **Use staged validation.** Keep separate evidence for infrastructure
    creation, application health, CI/CD, monitoring, alerting, and load
    testing. Do not report a test as successful without its
    corresponding output or screenshot.
5.  **Protect the project budget.** Monitor resource usage during the
    lab, keep a cleanup checklist, and destroy billable resources when
    testing is complete.
6.  **Preserve recovery information.** Back up Terraform state securely
    and retain deployment outputs, logs, and screenshots without
    exposing credentials or tokens.

## 7. Follow-up actions

-   For a future run, confirm the Learner Lab permissions and node
    bootstrap compatibility before `terraform apply`.
-   Resolve the monitoring PVC and scheduling issue, then verify
    Prometheus alerts and Grafana dashboards.
-   Re-run and capture the application, failure-simulation, and
    load-testing scenarios only when the EKS cluster is healthy.
-   Verify that no project EC2 instances, load balancers, EBS volumes,
    NAT gateways, or unused Elastic IPs remain.
-   Keep the Terraform state bucket until all verification and evidence
    collection are complete; remove it only when it is no longer needed.

------------------------------------------------------------------------

**Conclusion:** The project provided practical experience with
Terraform, Amazon EKS, Jenkins, container security, Kubernetes
monitoring, and AWS FinOps. The main operational lesson was to validate
the permissions and constraints of the target cloud environment before
provisioning dependent services. This blameless review focuses on
improving the process and making a future deployment more predictable.
