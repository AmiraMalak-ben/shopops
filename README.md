# ShopOps – DevOps CI/CD and Monitoring on AWS

![Project Banner](./docs/images/banner.png)

<div align="center">

# ShopOps

**Cloud-Native Retail Application – DevOps Automation on AWS**

![AWS](https://img.shields.io/badge/AWS-Cloud-orange)
![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC)
![Kubernetes](https://img.shields.io/badge/Orchestration-Kubernetes-326CE5)
![Jenkins](https://img.shields.io/badge/CI%2FCD-Jenkins-D24939)
![Monitoring](https://img.shields.io/badge/Monitoring-Prometheus%20%7C%20Grafana-E6522C)
![License](https://img.shields.io/badge/Project-Educational-blue)

</div>

## 1. Project Overview

ShopOps is a DevOps project based on the AWS Retail Sample application. Its objective is to demonstrate how a cloud-native retail application can be deployed, automated, monitored, tested under load, and managed using modern DevOps tools and AWS services.

The project implements an infrastructure on Amazon Web Services using Terraform, Amazon EKS for container orchestration, Jenkins for CI/CD automation, and Prometheus and Grafana for monitoring.

It also integrates AWS services such as Amazon ECR, DynamoDB, Amazon CloudWatch, Amazon SNS, and AWS Lambda.

The main objectives are:

- Automate cloud infrastructure provisioning using Terraform.
- Deploy a containerized retail application on Amazon EKS.
- Build a CI/CD pipeline with Jenkins.
- Scan container images for vulnerabilities using Trivy.
- Store and manage container images in Amazon ECR.
- Monitor Kubernetes workloads and infrastructure.
- Configure alerts and incident recording.
- Test application scalability using Kubernetes Horizontal Pod Autoscaler (HPA).
- Apply FinOps practices by removing unused AWS resources.

**This project is intended for educational purposes and is not designed for production use.**

## 2. Application Architecture

The application is based on the AWS Containers Retail Sample. It provides an online retail storefront with a product catalog, shopping cart, and checkout functionality.

Its microservices architecture separates the application into independent components.

| Component | Technology | Responsibility |
|---|---|---|
| UI | Java | Storefront user interface |
| Catalog | Go | Product catalog API |
| Cart | Java | Shopping cart API |
| Orders | Java | Order management |
| Checkout | Node.js | Checkout orchestration |

The application uses different persistence backends, including MariaDB, Redis, and DynamoDB.

### Application Architecture

![Application Architecture](./docs/images/architecture.png)

### Storefront

![Application Screenshot](./docs/images/screenshot.png)

## 3. DevOps Architecture

The ShopOps infrastructure was designed around the following workflow:

1. Developers push application changes to GitHub.
2. Jenkins detects or executes the pipeline.
3. The pipeline builds the application image.
4. Trivy scans the image for vulnerabilities.
5. The image is pushed to Amazon ECR.
6. Jenkins updates the Kubernetes deployment.
7. Amazon EKS runs the application containers.
8. Prometheus collects metrics and evaluates alerting rules.
9. Grafana displays monitoring dashboards.
10. CloudWatch, SNS, and Lambda support infrastructure alerting and incident handling.

### Main AWS Resources

| AWS Service | Purpose |
|---|---|
| Amazon EKS | Kubernetes cluster |
| Amazon EC2 | Jenkins server and worker infrastructure |
| Amazon ECR | Container image repositories |
| Amazon VPC | Network infrastructure |
| Amazon DynamoDB | Shopping cart and incident data |
| Amazon S3 | Terraform state and incident archive |
| Amazon CloudWatch | Infrastructure metrics and alarms |
| Amazon SNS | Alert notifications |
| AWS Lambda | Incident processing |

## 4. Technology Stack

| Category | Tools |
|---|---|
| Cloud provider | AWS Academy Learner Lab |
| Infrastructure as Code | Terraform |
| Containerization | Docker |
| Container orchestration | Kubernetes, Amazon EKS |
| CI/CD | Jenkins |
| Container registry | Amazon ECR |
| Security scanning | Trivy |
| Monitoring | Prometheus, Grafana |
| Infrastructure monitoring | Amazon CloudWatch |
| Alerting | Prometheus Alertmanager, Amazon SNS |
| Serverless processing | AWS Lambda |
| Database | DynamoDB, MariaDB, Redis |
| Version control | Git, GitHub |
| Operating environment | Windows, PowerShell |

## 5. Repository Structure

The main project structure is organized as follows:

```text
shopops/
│
├── docs/
│   ├── images/
│   ├── screenshots/
│   └── grafana-dashboard.json
│
├── k8s/
│   ├── monitoring-values.yaml
│   └── crashloop-test.yaml
│
├── scripts/
│   ├── deploy-k8s.sh
│   ├── load-test.sh
│   └── cleanup.sh
│
├── terraform/
│   ├── backend.tf
│   ├── main.tf
│   ├── eks.tfvars
│   ├── eks.tf
│   └── ...
│
├── src/
│   ├── ui/
│   ├── catalog/
│   ├── cart/
│   ├── orders/
│   └── checkout/
│
├── Jenkinsfile
└── README.md
```

## 6. Infrastructure Provisioning with Terraform

Terraform was used to provision and manage the AWS infrastructure.

The configuration was adapted to the AWS Academy Learner Lab account, including the backend configuration and the EKS deployment settings.

The main deployment configuration included:

- AWS region: `us-east-1`
- EKS cluster: `eks-shopops`
- Kubernetes version: `1.35`
- Worker node group: `shopops-workers`
- Desired worker nodes: 2
- Minimum worker nodes: 1
- Maximum worker nodes: 3
- Worker instance type: `t3.medium`

### Terraform deployment

```powershell
cd terraform

terraform init

terraform validate

terraform plan -var-file="eks.tfvars"

terraform apply -var-file="eks.tfvars"
```

After deployment, Terraform provided outputs such as the cluster name, ECR repository URLs, and Jenkins server address.

The Kubernetes configuration was then connected to the EKS cluster:

```powershell
aws eks update-kubeconfig --name eks-shopops --region us-east-1

kubectl get nodes
```

## 7. Application Deployment on Amazon EKS

The retail application was deployed into the `retail` Kubernetes namespace.

The deployment script was used to install the application:

```powershell
.\scripts\deploy-k8s.sh eks
```

The Kubernetes resources were checked using:

```powershell
kubectl get pods -n retail

kubectl get services -n retail

kubectl get deployments -n retail
```

The storefront was accessed through the external address of the UI LoadBalancer service.

The application demonstration included:

- Displaying the Secret Shop homepage.
- Exploring the Mission Critical Gear section.
- Adding a product to the shopping cart.
- Checking the cart contents and subtotal.
- Verifying the shopping cart backend.

## 8. CI/CD Pipeline with Jenkins

Jenkins was deployed on an EC2 instance and configured to automate the application delivery process.

The Jenkins pipeline was organized into the following stages:

1. Resolve Target Environment.
2. Build application image.
3. Scan image with Trivy.
4. Push image to Amazon ECR.
5. Update the Kubernetes deployment.
6. Verify the rollout.

The pipeline was defined in the repository's `Jenkinsfile`.

The Jenkins job was named:

```text
shopops-ui-pipeline
```

The Jenkins dashboard was accessible through port `8080`.

The successful pipeline execution was verified through the Jenkins interface, including a successful build status.

The Kubernetes deployment was also checked with:

```powershell
kubectl rollout status deployment/ui -n retail
```

## 9. Monitoring with Prometheus and Grafana

Prometheus and Grafana were deployed using the `kube-prometheus-stack` Helm chart.

Prometheus was responsible for collecting Kubernetes metrics and evaluating alerting rules, while Grafana provided dashboards for visualizing resource consumption.

### Prometheus

The monitoring configuration included two main alerting rules:

- `ShopOpsPodCrashLooping`
- `ShopOpsPodNotReady`

These rules were designed to detect pods that repeatedly crash or fail to become ready.

Prometheus was accessed locally using port forwarding:

```powershell
kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090
```

### Grafana

Grafana was used to visualize:

- CPU usage.
- Memory usage.
- Kubernetes namespace resources.
- Individual pod resource consumption.
- Node-level metrics.

The Grafana interface was accessed using:

```powershell
kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
```

The dashboards included Kubernetes Compute Resources and Node Exporter views.

## 10. Failure Simulation and Alerting

A failure scenario was designed to test the monitoring system.

A test pod was launched in the retail namespace:

```powershell
kubectl run crashloop-test -n retail --image=busybox -- /bin/sh -c "exit 1"
```

The pod was expected to enter a crash loop, allowing Prometheus to evaluate the configured alerting rules.

The alerts were then inspected in Prometheus.

After the test, the temporary pod was removed:

```powershell
kubectl delete pod crashloop-test -n retail
```

## 11. CloudWatch, SNS, Lambda and Incident Management

AWS monitoring services were integrated to complement Kubernetes monitoring.

### CloudWatch

CloudWatch was used to observe infrastructure metrics and configure alarms.

One of the configured alarms was:

```text
shopops-worker-high-cpu
```

### SNS and Lambda

Amazon SNS was configured to distribute alarm notifications.

An AWS Lambda function named `shopops-incident-handler` was used to process incident events.

### DynamoDB

Incident information was stored in the DynamoDB table:

```text
shopops-incidents
```

The shopping cart data was stored separately in:

```text
shopops-carts
```

The incident records could be inspected using:

```powershell
aws dynamodb scan --table-name shopops-incidents --region us-east-1
```

## 12. Load Testing and Autoscaling

The project included a load-testing script designed to generate traffic against the application and observe Kubernetes autoscaling behavior.

The test was launched using:

```powershell
.\scripts\load-test.sh http://<ELB_UI> 90
```

The Horizontal Pod Autoscaler (HPA) monitored CPU utilization and adjusted the number of application replicas according to the configured target.

The configuration used:

- Minimum replicas: 2
- Maximum replicas: 5
- CPU utilization target: 50%

The autoscaler could be monitored with:

```powershell
kubectl get hpa -n retail --watch
```

Deployment history and rollback were also part of the project:

```powershell
kubectl rollout history deployment/ui -n retail

kubectl rollout undo deployment/ui -n retail
```

## 13. Cleanup and FinOps

Resource cleanup was an important part of the project because the infrastructure was deployed using AWS Academy Learner Lab credits.

The cleanup process included:

- Removing Kubernetes LoadBalancer services.
- Removing the retail application.
- Uninstalling the monitoring stack.
- Deleting persistent volume claims.
- Destroying Terraform-managed AWS infrastructure.

The Terraform cleanup command was:

```powershell
terraform destroy -var-file="eks.tfvars" -auto-approve
```

The completed cleanup reported:

```text
Destroy complete! Resources: 0 added, 0 changed, 30 destroyed.
```

The EKS cluster was subsequently checked to confirm that it no longer existed.

The remaining AWS resources, such as the Terraform state bucket, were kept until the final verification to preserve the infrastructure state.

## 14. Project Results

The project brought together infrastructure provisioning, application deployment, CI/CD automation, monitoring, alerting, and resource management.

| Area | Implementation |
|---|---|
| Infrastructure | Terraform-managed AWS resources |
| Container orchestration | Amazon EKS |
| Application delivery | Kubernetes |
| CI/CD | Jenkins pipeline |
| Image security | Trivy |
| Image storage | Amazon ECR |
| Monitoring | Prometheus and Grafana |
| Infrastructure alarms | CloudWatch |
| Incident processing | SNS and Lambda |
| Incident storage | DynamoDB |
| Scalability | Kubernetes HPA |
| Resource management | Terraform destroy |

## 15. Screenshots and Demonstration

Project evidence and screenshots are stored in the `docs/screenshots/` directory.

The demonstration video covers the main project stages:

1. Infrastructure deployment.
2. Retail application functionality.
3. Jenkins CI/CD pipeline.
4. Prometheus and Grafana monitoring.
5. Failure simulation and alerting.
6. AWS CloudWatch and incident management.
7. Load testing and autoscaling.
8. Infrastructure cleanup.

## 16. Original Project and License

This project is based on the [AWS Containers Retail Sample Application](https://github.com/aws-containers/retail-store-sample-app).

The original application provides the retail microservices, storefront, and containerized application components used as the foundation of ShopOps.

The ShopOps infrastructure, automation, monitoring, and deployment configuration were adapted for this educational DevOps project.

The original application is distributed under the MIT-0 License. Refer to the original repository for its license and third-party dependency notices.

---

**Project:** ShopOps  
**Cloud Platform:** AWS Academy Learner Lab  
**Region:** `us-east-1`  
**Kubernetes Cluster:** `eks-shopops`  
**Repository:** [AmiraMalak-ben/shopops](https://github.com/AmiraMalak-ben/shopops)